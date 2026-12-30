module Rbmonitor
  module Helpers
    def update_cluster_config(resource)
      # BETWEEN MANAGERS (Latency, pkts_lost and pkts_percent_rcv)

      begin
        # Calculate next manager to calculate metrics with it
        managers = resource['managers']
        if managers.length > 1
          next_manager = managers.at((managers.index(resource['hostname']) + 1) % managers.length)
          next_manager_ip = node.default['redborder']['cluster_info'][next_manager]['ip']
          sensor = {
            'timeout' => 5,
            'sensor_name' => next_manager,
            'sensor_ip' => next_manager_ip,
            'community' => resource['community'],
            'snmp_version' => '2c',
            # ping plugin of redborder-monitor (unprivileged ICMP socket): fping cannot run in
            # its sandbox (file capability cap_net_raw with an empty CapabilityBoundingSet)
            'monitors' => [
              { 'name': 'latency', 'plugin': 'ping',
                'params': { 'host': "#{next_manager}.node", 'metric': 'latency', 'count': 3, 'interval_ms': 100 }, 'unit': 'ms' },
              { 'name': 'pkts_lost', 'plugin': 'ping',
                'params': { 'host': "#{next_manager}.node", 'metric': 'packet_loss', 'count': 10, 'interval_ms': 20 }, 'unit': '%' },
              { 'name': 'pkts_percent_rcv', 'op': '100 - pkts_lost', 'unit': '%' },
            ],
          }
          node.run_state['rbmonitor']['count'] = node.run_state['rbmonitor']['count'] + 3
          node.run_state['rbmonitor']['config']['sensors'].push(sensor)
        end
      rescue
        puts 'Cant access to manager list, skipping metrics between managers'
      end
    end
  end
end
