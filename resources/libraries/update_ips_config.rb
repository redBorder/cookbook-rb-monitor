module Rbmonitor
  module Helpers
    PERFMONITOR_STATS = '/usr/lib/redborder/bin/rb_get_perfmonitor_stats.sh'.freeze

    # snort perfmonitor stats of a group, one value per instance (split ';'): name, param of
    # rb_get_perfmonitor_stats.sh, unit and how the instances are joined (as the webui categories)
    SNORT_GROUP_MONITORS = [
      %w(pkt_drop_percent pkt_drop_percent % mean),
      %w(wire_bits_per_sec_realtime wire_bits_per_sec_realtime bps sum),
      %w(packets_wire_per_sec_realtime packets_wire_per_sec_realtime pps sum),
      %w(alerts_per_second alerts_per_second alerts/s sum),
      %w(new_sessions_per_second new_sessions_per_second sessions/s sum),
      %w(total_sessions total_sessions sessions sum),
      %w(snort_cpu snort_cpu % mean),
      %w(patmatch_percent patmatch_percent % mean),
      %w(avg_bytes_per_wire_packet avg_bytes_per_wire_packet bytes mean),
    ].freeze

    # Snort groups of this IPS whose instances write perfmonitor stats (snort 2): id, name and uuid
    def snort_groups_with_stats
      return [] unless ::File.exist?(PERFMONITOR_STATS)

      groups = node['redborder'] && node['redborder']['snort'] && node['redborder']['snort']['groups']
      return [] unless groups.respond_to?(:each_pair)

      groups.each_pair.map do |id, group|
        next unless group.respond_to?(:[]) && group['name'] && group['group_uuid']
        next if ::Dir.glob("/var/log/snort/#{id}/instance-*/stats").empty?

        { 'id' => id.to_s, 'name' => group['name'].to_s, 'uuid' => group['group_uuid'].to_s }
      end.compact
    end

    # One sensor per snort group, named and enriched as its IPS_GROUP sensor of the webui, so its
    # data go to that sensor. The stats files are readable without root.
    def update_ips_config(resource)
      snort_groups_with_stats.each do |group|
        monitors = SNORT_GROUP_MONITORS.map do |name, param, unit, op|
          { 'name': name, 'system': "#{PERFMONITOR_STATS} -g #{group['id']} -d 120 -p '#{param}' 2>/dev/null",
            'unit': unit, 'split': ';', 'split_op': op, 'name_split_suffix': '_per_instance', 'instance_prefix': 'instance-' }
        end
        node.run_state['rbmonitor']['config']['sensors'].push(
          'timeout' => 10,
          'sensor_name' => group['name'],
          'sensor_ip' => '127.0.0.1',
          'community' => resource['community'],
          'snmp_version' => '2c',
          'enrichment' => { 'sensor_uuid' => group['uuid'] },
          'monitors' => monitors
        )
        node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + monitors.size
      end
    rescue => e
      puts "Error reading the snort groups, skipping their monitors: #{e.message}"
    end
  end
end
