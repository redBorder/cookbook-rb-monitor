# Cookbook:: rbmonitor
# Provider:: config

include Rbmonitor::Helpers

action :add do
  begin
    config_dir = new_resource.config_dir
    kafka_topic = new_resource.kafka_topic
    hostname = new_resource.name
    hostip = new_resource.hostip
    secrets = snmp_secrets
    log_level = new_resource.log_level

    # TODO: this should be pass as resource
    user = 'redborder-monitor'

    device_nodes = new_resource.device_nodes
    snmp_nodes = new_resource.snmp_nodes
    redfish_nodes = new_resource.redfish_nodes
    ipmi_nodes = new_resource.ipmi_nodes
    http_agent_nodes = new_resource.http_agent_nodes
    flow_nodes = new_resource.flow_nodes
    proxy_flow_nodes = new_resource.proxy_flow_nodes
    proxy_device_nodes = new_resource.proxy_device_nodes
    proxy_snmp_nodes = new_resource.proxy_snmp_nodes
    proxy_redfish_nodes = new_resource.proxy_redfish_nodes
    proxy_ipmi_nodes = new_resource.proxy_ipmi_nodes
    proxy_http_agent_nodes = new_resource.proxy_http_agent_nodes
    vmware_exsi_nodes = new_resource.vmware_exsi_nodes
    vmware_exsi_vm_nodes = new_resource.vmware_exsi_vm_nodes
    proxy_vmware_exsi_nodes = new_resource.proxy_vmware_exsi_nodes
    proxy_vmware_exsi_vm_nodes = new_resource.proxy_vmware_exsi_vm_nodes
    managers = new_resource.managers
    proxy_nodes = new_resource.proxy_nodes
    cluster = new_resource.cluster

    dnf_package 'redborder-monitor' do
      action :upgrade
    end

    # TODO: Check if this go here or should be in Require in the spec file
    # Installation of required utilities
    utilities = %w(atop bc net-snmp-utils fping pcstat bcc-tools)
    utilities.each do |utility|
      dnf_package utility do
        action :upgrade
      end
    end

    execute 'create_user' do
      command "/usr/sbin/useradd #{user}"
      ignore_failure true
      not_if "getent passwd #{user}"
    end

    directory config_dir do
      owner 'root'
      group 'root'
      mode '755'
    end

    resource = {}
    resource['kafka_topic'] = kafka_topic
    resource['hostname'] = hostname
    resource['hostip'] = hostip
    resource['config_dir'] = config_dir
    resource['snmp_secrets'] = secrets
    resource['log_level'] = log_level
    resource['ipc_address'] = new_resource.ipc_address
    resource['device_nodes'] = device_nodes
    resource['snmp_nodes'] = snmp_nodes
    resource['redfish_nodes'] = redfish_nodes
    resource['ipmi_nodes'] = ipmi_nodes
    resource['http_agent_nodes'] = http_agent_nodes
    resource['flow_nodes'] = flow_nodes # In proxy, flow_nodes turned to not be nodes
    resource['proxy_flow_nodes'] = proxy_flow_nodes
    resource['proxy_device_nodes'] = proxy_device_nodes
    resource['proxy_snmp_nodes'] = proxy_snmp_nodes
    resource['proxy_redfish_nodes'] = proxy_redfish_nodes
    resource['proxy_ipmi_nodes'] = proxy_ipmi_nodes
    resource['proxy_http_agent_nodes'] = proxy_http_agent_nodes
    resource['vmware_exsi_nodes'] = vmware_exsi_nodes
    resource['vmware_exsi_vm_nodes'] = vmware_exsi_vm_nodes
    resource['proxy_vmware_exsi_nodes'] = proxy_vmware_exsi_nodes
    resource['proxy_vmware_exsi_vm_nodes'] = proxy_vmware_exsi_vm_nodes
    resource['managers'] = managers
    resource['proxy_nodes'] = proxy_nodes
    resource['cluster'] = cluster

    # redborder-monitor keeps its status socket on a reload (it compares the new
    # address with the config it has just replaced): a new address needs a restart
    config_file = "#{config_dir}/config.json"
    current_ipc = ::File.exist?(config_file) ? ::File.read(config_file)[/"ipc_socket_path"\s*:\s*"([^"]*)"/, 1] : nil
    ipc_changed = current_ipc.to_s != resource['ipc_address'].to_s

    template "#{config_dir}/snmp.conf" do
      source 'snmp.conf.erb'
      owner 'root'
      group user
      cookbook 'rbmonitor'
      mode '0640'
      retries 2
      sensitive true
      variables(secrets: secrets)
    end

    template "#{config_dir}/config.json" do
      source 'config.json.erb'
      owner 'root'
      group user
      cookbook 'rbmonitor'
      mode '0640'
      sensitive true
      retries 2
      variables(resource: resource)
      helpers Rbmonitor::Helpers
      notifies(ipc_changed ? :restart : :reload, 'service[redborder-monitor]', :delayed)
    end

    service 'redborder-monitor' do
      service_name 'redborder-monitor'
      supports status: true, restart: true, start: true, reload: true, enable: true
      action [:enable, :start]
    end
    # rb-keepalived-status.timer (redborder-manager) reads, as root, the state of the VIPs
    # for the keepalived monitors: redborder-monitor cannot use sudo (NoNewPrivileges)
    service 'rb-keepalived-status.timer' do
      action Object.new.extend(Rbmonitor::Helpers).keepalived_vips.any? ? [:enable, :start] : [:stop, :disable]
      only_if { ::File.exist?('/usr/lib/systemd/system/rb-keepalived-status.timer') }
    end
    # rb-root-monitors.timer (redborder-manager) reads, as root, the IPMI sensors and the
    # page cache hits: redborder-monitor cannot use sudo (NoNewPrivileges)
    service 'rb-root-monitors.timer' do
      action Object.new.extend(Rbmonitor::Helpers).root_monitors?(node) ? [:enable, :start] : [:stop, :disable]
      only_if { ::File.exist?('/usr/lib/systemd/system/rb-root-monitors.timer') }
    end
    Chef::Log.info('cookbook redborder-monitor has been processed.')
  rescue => e
    Chef::Log.error(e.message)
  end
end

action :remove do
  begin
    service 'redborder-monitor' do
      service_name 'redborder-monitor'
      supports status: true, restart: true, start: true, enable: true, disable: true
      action [:disable, :stop]
    end
    Chef::Log.info('cookbook redborder-monitor has been processed.')
  rescue => e
    Chef::Log.error(e.message)
  end
end
