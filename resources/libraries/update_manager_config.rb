module Rbmonitor
  module Helpers
    # Metric of rb_keepalived_status.sh => unit
    KEEPALIVED_METRICS = { 'state' => 'state', 'transition' => 'epoch', 'priority' => 'priority', 'vip' => 'bool',
                           'redirect' => 'bool', 'redirect_permanent' => 'bool', 'selinux' => 'bool' }.freeze

    # Monitors that need root (IPMI, page cache): rb-root-monitors.timer (redborder-manager)
    # reads them as root, redborder-monitor cannot use sudo (NoNewPrivileges, PrivateDevices)
    ROOT_MONITORS = '/usr/lib/redborder/bin/rb_root_monitors.sh'.freeze

    def ipmi_device?
      ::File.exist?('/dev/ipmi0') || ::File.exist?('/dev/ipmi/0') || ::File.exist?('/dev/ipmidev/0')
    end

    # log.dir of server.properties (/var/lib/kafka, /tmp/kafka before)
    def kafka_datadir
      dir = ::File.exist?('/etc/kafka/server.properties') && ::File.read('/etc/kafka/server.properties')[/^\s*log\.dirs?\s*=\s*([^,\s]+)/, 1]
      (dir || '/var/lib/kafka').chomp('/')
    end

    def kafka_monitors?(node)
      node['redborder']['services']['kafka'] == true && ::File.exist?(kafka_datadir)
    end

    # rb-root-monitors.timer has something to read in this node
    def root_monitors?(node)
      ipmi_device? || kafka_monitors?(node)
    end

    def root_monitor(name)
      "#{ROOT_MONITORS} -m #{name} 2>/dev/null"
    end

    # VIPs of the vrrp_instances of keepalived in this node
    def keepalived_vips(conf = '/etc/keepalived/keepalived.conf')
      return [] unless ::File.exist?(conf)

      vips = []
      inside = false
      ipblock = false
      ::File.foreach(conf) do |line|
        if line =~ /^\s*vrrp_instance\s/
          inside = true
        elsif line =~ /^\s*(virtual_server|vrrp_sync_group|global_defs)\s/
          inside = false
          ipblock = false
        elsif inside && line =~ /virtual_ipaddress\s*\{/
          ipblock = true
        elsif ipblock && line.include?('}')
          ipblock = false
        elsif ipblock && (ip = line[/^\s*(\d{1,3}(?:\.\d{1,3}){3})/, 1])
          vips << ip
        end
      end
      vips.uniq
    rescue StandardError => e
      Chef::Log.warn("keepalived VIPs not read: #{e.message}")
      []
    end

    def update_manager_config(resource)
      snmp_monitors = []

      begin
        monitor_dg = data_bag_item('rBglobal', 'monitors')
      rescue
        monitor_dg = {}
      end

      begin
        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('load_1')
          snmp_monitors.push({ 'name': 'load_1', 'oid': 'UCD-SNMP-MIB::laLoad.1', 'unit': '%' })
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
        end

        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('cpu')
          snmp_monitors.push({ 'name': 'cpu_idle', 'oid': 'UCD-SNMP-MIB::ssCpuIdle.0', 'send': 0, 'unit': '%' })
          snmp_monitors.push({ 'name': 'cpu', 'op': '100-cpu_idle', 'unit': '%' })
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 2
        end

        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('memory') || monitor_dg['monitors'].include?('memory_buffer') || monitor_dg['monitors'].include?('memory_cache')
          snmp_monitors.push({ 'name': 'memory_total', 'oid': 'UCD-SNMP-MIB::memTotalReal.0', 'send': 0, 'unit': 'kB' })
          snmp_monitors.push({ 'name': 'memory_free', 'oid': 'UCD-SNMP-MIB::memAvailReal.0', 'send': 0, 'unit': 'kB' })
          snmp_monitors.push({ 'name': 'memory_total_buffer', 'oid': 'UCD-SNMP-MIB::memBuffer.0', 'send': 0, 'unit': 'kB' })
          snmp_monitors.push({ 'name': 'memory_total_cache', 'oid': 'UCD-SNMP-MIB::memCached.0', 'send': 0, 'unit': 'kB' })
          if monitor_dg['monitors'].nil? || monitor_dg['monitors'].include?('memory')
            snmp_monitors.push({ 'name': 'memory', 'op': '100 * (memory_total - memory_free-memory_total_buffer - memory_total_cache) / memory_total', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if monitor_dg['monitors'].nil? || monitor_dg['monitors'].include?('memory_buffer')
            snmp_monitors.push({ 'name': 'memory_buffer', 'op': '100 * memory_total_buffer / memory_total', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if monitor_dg['monitors'].nil? || monitor_dg['monitors'].include?('memory_cache')
            snmp_monitors.push({ 'name': 'memory_cache', 'op': '100 * memory_total_cache / memory_total', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 4
        end

        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('swap')
          if node.automatic['memory'] && node.automatic['memory']['swap'] && node.automatic['memory']['swap']['total'] && node.automatic['memory']['swap']['total'].to_i > 0
            snmp_monitors.push({ 'name': 'swap_total', 'oid': 'UCD-SNMP-MIB::memTotalSwap.0', 'send': 0, 'unit': 'kB', 'integer': 1 })
            snmp_monitors.push({ 'name': 'swap_free', 'oid': 'UCD-SNMP-MIB::memAvailSwap.0', 'send': 0, 'unit': 'kB', 'integer': 1 })
            snmp_monitors.push({ 'name': 'swap', 'op': '100 * (swap_total - swap_free) / swap_total', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 3
          end
        end

        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('avio')
          snmp_monitors.push({ 'name': 'avio', 'system': "atop 2 2 |grep avio |  awk '{print $15}' | paste -s -d'+' | sed 's/^/scale=3; (/' | sed 's|$|)/2|' | bc", 'unit': 'ms' })
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
        end

        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('disk')
          snmp_monitors.push({ 'name': 'disk', 'oid': 'UCD-SNMP-MIB::dskPercent.1', 'unit': '%' })
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
        end

        if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('disk_load')
          snmp_monitors.push({ 'name': 'disk_load', 'system': "snmptable -v 2c -c redBorder 127.0.0.1 diskIOTable|grep ' dm-0 ' | awk '{print $7}'", 'unit': '%' })
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
        end

        if File.exist?('/dev/mapper/vg_rbdata-lv_aggregated')
          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('disk_aggregated')
            snmp_monitors.push({ 'name': 'disk_aggregated', 'oid': 'UCD-SNMP-MIB::dskPercent.2', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('disk_aggregated_load')
            snmp_monitors.push({ 'name': 'disk_aggregated_load', 'system': "snmptable -v 2c -c redBorder 127.0.0.1 diskIOTable|grep ' dm-1 ' | awk '{print $7}'", 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end
        end

        if File.exist?('/dev/mapper/vg_rbdata-lv_raw')
          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('disk_raw')
            snmp_monitors.push({ 'name': 'disk_raw', 'oid': 'UCD-SNMP-MIB::dskPercent.2', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
            snmp_monitors.push({ 'name': 'disk_raw', 'oid': 'UCD-SNMP-MIB::dskPercent.3', 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('disk_raw_load')
            snmp_monitors.push({ 'name': 'disk_raw_load', 'system': "snmptable -v 2c -c redBorder 127.0.0.1 diskIOTable|grep ' dm-2 ' | awk '{print $7}'", 'unit': '%' })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end
        end
      rescue
        puts 'Error, cant access to SNMP monitors, skipping snmp monitors'
      end

      # IPMI monitors
      begin
        monitor_dg = data_bag_item('rBglobal', 'monitors')
      rescue
        monitor_dg = {}
      end

      ipmi_monitors = []

      begin
        if ipmi_device?
          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('system_temp')
            ipmi_monitors.push({ 'name': 'system_temp', 'system': root_monitor('system_temp'), 'unit': 'celsius', 'integer': 1 })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('peripheral_temp')
            ipmi_monitors.push({ 'name': 'peripheral_temp', 'system': root_monitor('peripheral_temp'), 'unit': 'celsius', 'integer': 1 })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('pch_temp')
            ipmi_monitors.push({ 'name': 'pch_temp', 'system': root_monitor('pch_temp'), 'unit': 'celsius', 'integer': 1 })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end

          if !monitor_dg['monitors'] || monitor_dg['monitors'].include?('fan')
            ipmi_monitors.push({ 'name': 'fan', 'system': root_monitor('fan'), 'unit': 'rpm', 'name_split_suffix': '_per_instance', 'split': ';', 'split_op': 'mean', 'instance_prefix': 'fan-', 'integer': 1 })
            node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
          end
        end
      rescue
        puts 'Error, cant access to IPMI, skipping ipmi monitors'
      end

      # Kafka monitors
      kafka_monitors = []
      begin
        if kafka_monitors?(node)
          kafka_monitors.push({ 'name': 'kafka_disk_cached_pages', 'system': "find #{kafka_datadir}/ \\( -size +1 -a -! -type d \\) -exec /usr/local/bin/pcstat -terse {} \\+ | awk -F',' '{s+=$5;c+=$6}END{print c/s*100}'", 'unit': '%' })
          kafka_monitors.push({ 'name': 'cache_hits', 'system': root_monitor('cache_hits'), 'unit': '%' })
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
        end
      rescue
        puts 'Error, cant access to Kafka, skipping kafka monitors'
      end

      # Calculate used memory per service
      memory_monitors = ['/* MEMORY PER SERVICE */']
      begin
        services = node['redborder']['services'] || []
        systemd_services = node['redborder']['systemdservices'] || []

        service_enablement = {}
        systemd_services.each do |service_name, systemd_name|
          service_enablement[systemd_name.first] = services[service_name]
        end

        enabled_services = service_enablement.select { |_, v| v == true }

        enabled_services.each_key do |service|
          serv = service.gsub('-', '_')
          memory_monitors.push({ 'name': "memory_total_#{serv}", 'unit': 'kB', 'integer': 1, 'send': 0, 'system': "/usr/lib/redborder/bin/rb_mem.sh -n #{service} 2>/dev/null" })
          memory_monitors.push({ 'name': "memory_#{serv}", 'op': "100 * (memory_total_#{serv}) / memory_total", 'unit': '%' })
          node.run_state['rbmonitor']['count'] += 2
        end
      rescue
        puts 'Cant access to redborder service list, skipping memory services monitorization'
      end

      # State of each virtual IP of keepalived in this node (the instance is the VIP)
      keepalived_monitors = []
      keepalived_vips.each do |vip|
        keepalived_monitors.push('/* KEEPALIVED */') if keepalived_monitors.empty?
        KEEPALIVED_METRICS.each do |metric, unit|
          keepalived_monitors.push({ 'name': "keepalived_#{metric}", 'unit': unit, 'integer': 1, 'enrichment': { 'instance': vip },
                                     'system': "/usr/lib/redborder/bin/rb_keepalived_status.sh -v #{vip} -m #{metric} 2>/dev/null" })
          node.run_state['rbmonitor']['count'] += 1
        end
      end

      # Create monitors array
      manager_monitors = ['/* OID extracted from http://www.debianadmin.com/linux-snmp-oids-for-cpumemory-and-disk-statistics.html */']
      manager_monitors.concat(snmp_monitors)
      manager_monitors.concat(ipmi_monitors)
      manager_monitors.concat(kafka_monitors)
      manager_monitors.concat(memory_monitors)
      manager_monitors.concat(keepalived_monitors)

      if node.default['redborder']['services']['druid-middlemanager'] == true
        manager_monitors.push({ 'name': 'running_tasks', 'system': '/usr/lib/redborder/bin/rb_get_tasks.sh -u -n 2>/dev/null', 'unit': 'tasks', 'integer': 1 })
        node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 1
      end

      manager_sensor = {
        'timeout' => 5,
        'sensor_name' => node['rbname'] || resource['hostname'],
        'sensor_ip' => resource['hostip'],
        'community' => resource['community'],
        'snmp_version' => '2c',
        'monitors' => manager_monitors,
      }

      # Finally, add manager sensor to sensors array in config
      node.run_state['rbmonitor']['config']['sensors'].push(manager_sensor)
    end
  end
end
