module Rbmonitor
  module Helpers
    # Credentials generated per installation by redborder-manager, the same that the snmp
    # cookbook configures in snmpd. Empty if they cannot be read, there are no defaults.
    def snmp_secrets
      data_bag_item('rBglobal', 'snmp').to_hash
    rescue StandardError => e
      Chef::Log.error("SNMP credentials not read from rBglobal/snmp: #{e.message}")
      {}
    end

    # SNMPv3 params of a sensor that queries the snmpd of this node
    def local_snmp_params(resource)
      secrets = resource['snmp_secrets'] || {}
      {
        'snmp_version' => '3',
        'snmp_username' => secrets['username'].to_s,
        'snmp_security_level' => 'authPriv',
        'snmp_auth_protocol' => 'SHA256',
        'snmp_auth_password' => secrets['auth_password'].to_s,
        'snmp_priv_protocol' => 'AES',
        'snmp_priv_password' => secrets['priv_password'].to_s,
      }
    end

    # LA1 of a disk. The credentials are in snmp.conf, so they are not seen in ps
    def disk_load_command(resource, disk)
      "SNMPCONFPATH=#{resource['config_dir']} snmptable 127.0.0.1 UCD-DISKIO-MIB::diskIOTable|grep ' #{disk} ' | awk '{print $7}'"
    end
  end
end
