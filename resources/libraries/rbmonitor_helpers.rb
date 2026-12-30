module Rbmonitor
  module Helpers
    def enrich(resource_node)
      enrichment = {}

      if resource_node['rbname']
        enrichment['name'] = resource_node['rbname']
      end

      redborder = resource_node['redborder']

      return enrichment unless redborder

      if redborder['sensor_uuid']
        enrichment['sensor_uuid'] = redborder['sensor_uuid']
      end

      if redborder['service_provider']
        enrichment['service_provider'] = redborder['service_provider']
      end

      if redborder['service_provider_uuid']
        enrichment['service_provider_uuid'] = redborder['service_provider_uuid']
      end

      if redborder['namespace']
        enrichment['namespace'] = redborder['namespace']
      end

      if redborder['namespace_uuid']
        enrichment['namespace_uuid'] = redborder['namespace_uuid']
      end

      if redborder['organization']
        enrichment['organization'] = redborder['organization']
      end

      if redborder['organization_uuid']
        enrichment['organization_uuid'] = redborder['organization_uuid']
      end

      if redborder['campus']
        enrichment['campus'] = redborder['campus']
      end

      if redborder['campus_uuid']
        enrichment['campus_uuid'] = redborder['campus_uuid']
      end

      if redborder['deployment']
        enrichment['deployment'] = redborder['deployment']
      end

      if redborder['deployment_uuid']
        enrichment['deployment_uuid'] = redborder['deployment_uuid']
      end

      if redborder['market']
        enrichment['market'] = redborder['market']
      end

      if redborder['market_uuid']
        enrichment['market_uuid'] = redborder['market_uuid']
      end

      if redborder['building']
        enrichment['building'] = redborder['building']
      end

      if redborder['building_uuid']
        enrichment['building_uuid'] = redborder['building_uuid']
      end

      if redborder['floor']
        enrichment['floor'] = redborder['floor']
      end

      if redborder['floor_uuid']
        enrichment['floor_uuid'] = redborder['floor_uuid']
      end

      enrichment
    end

    def clean_snmp_command(command, redborder)
      replacements = {
        '%snmp_username'       => ['-u', redborder['snmp_username']],
        '%snmp_security_level' => ['-l', redborder['snmp_security_level']],
        '%snmp_auth_protocol'  => ['-a', redborder['snmp_auth_protocol']],
        '%snmp_auth_password'  => ['-A', redborder['snmp_auth_password']],
        '%snmp_priv_protocol'  => ['-x', redborder['snmp_priv_protocol']],
        '%snmp_priv_password'  => ['-X', redborder['snmp_priv_password']],
        '%sensor_ip'           => [nil, redborder['ipaddress']],
      }

      result = command.dup

      replacements.each do |placeholder, (flag, value)|
        if value.nil? || value.strip.empty?
          if flag
            result.gsub!(/#{Regexp.escape(flag)}\s*#{Regexp.escape(placeholder)}/, '')
          end
          result.gsub!(placeholder, '')
        else
          result.gsub!(placeholder, value)
        end
      end

      result.strip.squeeze('')
    end

    def monitors(resource_node)
      return [] unless resource_node && resource_node['redborder'] && resource_node['redborder']['monitors']

      monitors = []
      inserted = {}
      inserted_operations = []
      send_flag = 0

      begin
        data_bag = data_bag_item('rBglobal', 'monitors')
      rescue
        data_bag = {}
      end

      resource_node['redborder']['monitors'].each do |resource_node_monitor|
        monitor = resource_node_monitor.to_hash
        name    = monitor['name']
        operation = monitor['system']
        next unless name

        # skip if already inserted with the same operation if has operation or not allowed by data_bag
        monitors_list = data_bag['monitors']
        next unless (inserted[name].nil? || !inserted_operations.include?(operation)) && (monitors_list.nil? || monitors_list.include?(name))

        # decide send_flag for this monitor
        send_flag = resource_node['redborder']['monitors'].any? do |m|
          m = m.to_hash
          m['name'] == name && (m['send'].nil? || %w(1 true).include?(m['send'].to_s))
        end
        send_flag = send_flag ? 1 : 0

        # reorder keys: ensure 'name' first, 'send' last
        keys = monitor.keys.map(&:to_s).sort - %w(name send)
        keys.unshift('name')
        keys << 'send'

        keys.each do |k|
          next unless monitor[k].is_a?(String)
          val = monitor[k].dup

          val.gsub!('%sensor_ip', resource_node['ipaddress'].to_s)

          snmp_community = resource_node['redborder']['snmp_community']
          snmp_community = 'public' if snmp_community.nil? || snmp_community.empty?
          val.gsub!('%snmp_community', snmp_community)

          if monitor[k].is_a?(String) && monitor[k].include?('%snmp_')
            val = clean_snmp_command(val, resource_node['redborder'])
          end

          val.gsub!('%telnet_user', resource_node['redborder']['telnet_user'].to_s)
          val.gsub!('%telnet_password', resource_node['redborder']['telnet_password'].to_s)

          rest_user     = resource_node['redborder']['rest_api_user']
          rest_password = resource_node['redborder']['rest_api_password']
          redfish_user = resource_node['redborder']['redfish_user']
          redfish_password = resource_node['redborder']['redfish_password']
          ipmi_user = resource_node['redborder']['ipmi_user']
          ipmi_password = resource_node['redborder']['ipmi_password']
          ip            = resource_node['redborder']['ipaddress']

          # Update ip, user and password for IPMI monitors
          if (rest_user && rest_password) || (ipmi_user && ipmi_password)
            user = rest_user
            password = rest_password
            if ipmi_user && ipmi_password
              user = ipmi_user
              password = ipmi_password
            end
            cmd = "rb_get_sensor.sh -i #{ip} -u #{user} -p #{password}"
            val.gsub!('rb_get_sensor.sh', cmd)
          end

          # Update ip, user and password for REDFISH monitors
          if (rest_user && rest_password) || (redfish_user && redfish_password)
            user = rest_user
            password = rest_password
            if redfish_user && redfish_password
              user = redfish_user
              password = redfish_password
            end
            cmd = "rb_get_redfish.sh -i #{ip} -u #{user} -p #{password}"
            val.gsub!('rb_get_redfish.sh', cmd)
          end

          # Format monitor enrichment as a correct JSON being a Ruby hash if is a endpoint
          if monitor[k].is_a?(Hash) && !monitor[k]['endpoint'].nil?
            val = monitor[k]
          end

          monitor[k] = val
        end

        if monitor['params'].is_a?(Hash) && monitor['params']['host'].is_a?(String)
          monitor['params']['host'] = monitor['params']['host'].gsub('%sensor_ip', resource_node['ipaddress'].to_s)
        end
        monitor['send'] = send_flag
        inserted[name]  = true
        inserted_operations << operation
        monitors << monitor
      end

      monitors
    end

    # Sensors send their metrics to the manager http2k. Managers and proxies write to their own kafka.
    def http2k_output?
      return false unless node['redborder']['sensor_id'].to_i > 0
      return true if [true, 'true', 1, '1'].include?(node['redborder']['cloud'])

      !node.role?('manager') && !node.role?('proxy-sensor')
    end

    def update_config(resource)
      # Conf section
      kafka_topic = resource['kafka_topic']
      log_level = resource['log_level']

      # Keep the generated config in run_state so it is not saved into the node object
      node.run_state['rbmonitor'] = { 'count' => 0, 'config' => { 'sensors' => [], 'conf' => {} } }

      # Calls to add monitors
      update_cluster_config(resource)
      update_service_config(resource)
      update_manager_config(resource)
      update_ips_config(resource)
      update_sensors(resource)

      node.run_state['rbmonitor']['config']['conf'] = {
        'debug': log_level,
        'stdout': 0,
        'syslog': 0,
        'threads': [node.run_state['rbmonitor']['count'] / 8, 10].min,
        'timeout': 40,
        'max_snmp_fails': 2,
        'max_kafka_fails': 2,
        'sleep_main': 50,
        'sleep_worker': 5,
      }

      # Status (errors per sensor) for Monitor of the webui. Only the counters that
      # redborder-monitor already keeps: a query costs a pass over the sensors
      if resource['ipc_address'] && !resource['ipc_address'].empty?
        node.run_state['rbmonitor']['config']['conf']['ipc_socket_path'] = resource['ipc_address']
      end

      if http2k_output?
        node.run_state['rbmonitor']['config']['conf'].merge!(
          'http_endpoint': "https://http2k.#{node['redborder']['cdomain']}/rbdata/#{node['redborder']['sensor_uuid']}/rb_monitor",
          'http_max_total_connections': 10,
          'http_timeout': 10,
          'http_connttimeout': 5,
          'http_verbose': 0,
          'rb_http_max_messages': 1024,
          'rb_http_flush_timer': 1,
          # The cookbook rb-common creates the file when the certificate of http2k is valid
          'http_insecure': ![false, 'false'].include?(node.dig('redborder', 'http2k', 'insecure')) &&
                           !::File.exist?("/etc/redborder/manager-tls/http2k.#{node['redborder']['cdomain']}"),
          'rb_http_mode': 'normal'
        )
        # The cookbook rb-common installs the CA of the manager
        manager_ca = '/etc/redborder/manager-ca.crt'
        node.run_state['rbmonitor']['config']['conf']['http_ca_file'] = manager_ca if ::File.exist?(manager_ca)
      else
        node.run_state['rbmonitor']['config']['conf'].merge!(
         'kafka_broker': 'kafka.service',
         'kafka_timeout': 2,
         'kafka_topic': kafka_topic)
      end

      # Send the hash with all the sensors and the configuration to the template
      node.run_state['rbmonitor']['config']
    end
  end
end
