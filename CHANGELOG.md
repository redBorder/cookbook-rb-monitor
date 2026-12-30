cookbook-rb-monitor CHANGELOG
===============

## 1.5.3

  - Miguel Negrón
    - [566de75] Merge pull request #92 from redBorder/improvement/#28026_cookbook_sbom_deps
  - manegron
    - [908f336] Add the cookbook dependencies and the installed packages to the SBOM

## 1.5.2

  - Miguel Negrón
    - [28e0a79] Merge pull request #91 from redBorder/improvement/#28023_actions_node24
  - manegron
    - [a4f4abb] Update the pinned actions to their Node 24 versions

## 1.5.1

  - Miguel Negrón
    - [222ecda] Merge pull request #86 from redBorder/improvement/#27985_pin_ci_tools
  - manegron
    - [579b86a] Pin the CI tools and restrict the workflow token

## 1.5.0

  - Miguel Negrón
    - [c7a0398] Merge pull request #85 from redBorder/feature/#27968_ips_snort_monitors
  - manegron
    - [10d4b12] Add the snort monitors of each IPS group

## 1.4.2

  - Miguel Negrón
    - [8031c0b] Merge pull request #84 from redBorder/bugfix/#27961_cluster_ping_plugin
  - manegron
    - [6c1522b] Ping the other manager with the ping plugin

## 1.4.1

  - Miguel Negrón
    - [c8b8930] Merge pull request #83 from redBorder/bugfix/#27929_root_monitors
  - manegron
    - [b48a0a1] Read the monitors that need root from rb-root-monitors

## 1.4.0

  - Miguel Negrón
    - [7418db1] Merge pull request #82 from redBorder/improvement/#27940_monitor_status_tcp
  - manegron
    - [d7ecc0f] Fix the alignment that cookstyle reports
    - [892e966] Let redborder-monitor answer its status on TCP

## 1.3.0

  - Miguel Negrón
    - [9b78849] Merge pull request #81 from redBorder/improvement/#27927_keepalived_monitor
  - manegron
    - [c1eb0b7] Monitor the keepalived virtual IPs of the managers

## 1.2.4

  - Miguel Negrón
    - [9aa2882] Merge pull request #78 from redBorder/bugfix/#27467_service_memory_monitor
  - nilsver
    - [60c80e6] Run rb_mem.sh without sudo in the memory monitors

## 1.2.3

  - Miguel Negrón
    - [462ed52] Merge pull request #80 from redBorder/feature/sbom
  - manegron
    - [462ed52] Generate the SBOM and the vulnerability report of each release

## 1.2.2

  - Miguel Negrón
    - [9f1ec16] Use the kafka log.dir in the kafka_disk_cached_pages monitor (#79)

## 1.2.1

  - David Vanhoucke
    - [4641905] add default flush timer http

## 1.1.1

  - manegron
    - [8f5f4cb] Upload cookbook only if opscode-erchef is active

## 1.1.0

  - manegron
    - [0f7b6fc] Add missing floor and floor_uuid and building_uuid
    - [773fb59] Merge branch 'master' into development
    - [6841b42] Bump version
    - [57f3eb3] Set log level to 1 and stdout to 0 to avoid writting logs all the time
    - [268d93e] Merge with master
    - [513fa85] Release 1.0.0
    - [75b3581] Use run_state instead of default, and remove non use attributes (#71)
    - [43ef94d] Bump version
  - Miguel Negrón
    - [773fb59] Merge branch 'master' into development
    - [75b3581] Use run_state instead of default, and remove non use attributes (#71)
  - Vimesa
    - [19c711a] Merge branch 'master' into development
  - vimesa
    - [ab83a47] Release 0.9.2
  - david vhk
    - [012a2ff] Bug/#26087 adapt http timeouts and connections (#69)
    - [c8154af] fix loading next_manager information (#67)

## 1.0.1

  - manegron
    - [57f3eb3] Set log level to 1 and stdout to 0 to avoid writting logs all the time
    - [268d93e] Merge with master
    - [513fa85] Release 1.0.0
    - [75b3581] Use run_state instead of default, and remove non use attributes (#71)
    - [43ef94d] Bump version
  - Miguel Negrón
    - [75b3581] Use run_state instead of default, and remove non use attributes (#71)
  - Vimesa
    - [19c711a] Merge branch 'master' into development
  - vimesa
    - [ab83a47] Release 0.9.2
  - david vhk
    - [012a2ff] Bug/#26087 adapt http timeouts and connections (#69)
    - [c8154af] fix loading next_manager information (#67)

## 1.0.0

  - Miguel Negrón
    - [75b3581] Use run_state instead of default, and remove non use attributes (#71)
  - Vimesa
    - [19c711a] Merge branch 'master' into development
  - vimesa
    - [ab83a47] Release 0.9.2
  - david vhk
    - [012a2ff] Bug/#26087 adapt http timeouts and connections (#69)
    - [c8154af] fix loading next_manager information (#67)
  - manegron
    - [75b3581] Use run_state instead of default, and remove non use attributes (#71)
    - [43ef94d] Bump version

## 0.9.2

  - david vhk
    - [012a2ff] Bug/#26087 adapt http timeouts and connections (#69)

## 0.9.1

  - david vhk
    - [c8154af] fix loading next_manager information (#67)

## 0.9.0

  - Nils
    - [d32328e] update amount of threads
    - [72bce1e] remove unused parameter
    - [6275b31] fix bug with credentials govc
    - [d5e4b99] update sensor information
    - [5235843] fix role retrieval
    - [269e3aa] fix build of sensor hash
    - [5d186d2] update monitor config file for exsi vm sensors

## 0.8.1

  - Vimesa
    - [9510ec7] Modify some monitors so they can run on Rocky 9 (#61)

## 0.8.0

  - Nils
    - [d81924f] make exsi sensor show from proxy
    - [582ca5d] changed condition to add monitors for vmware exsi sensors
    - [30fd82d] implement govmomi instead of pyvmomi
    - [4790ffe] add vm and exsi nodes to config file

## 0.7.0

  - Pablo Pérez
    - [c0b9667] Lint cookstyle
    - [55c9028] Allow sensor without ipaddress if is http agent
    - [6d88b5f] Add http agent nodes
    - [ffb939a] Fix comment formatting in rbmonitor_helpers.rb
    - [4a8301e] Add monitors if have the same name with different operations
    - [c55036e] Add endpoint enrichment as json

## 0.6.0

  - Miguel Negrón
    - [cf4a67b] Merge pull request #57 from redBorder/bugfix/#25275_campus_enrichment
  - manegron
    - [cf4a67b] Merge pull request #57 from redBorder/bugfix/#25275_campus_enrichment
    - [05339dc] add deployment, deployment_uuid, market and market_uuid to enrichment
  - flopez
    - [87beb8a] remove white line
    - [ef3b777] Add campus and campus_uiid to enrichment

## 0.5.7

  - manegron
    - [148d175] Monitor all memory services

## 0.5.6

  - manegron
    - [e5a0a1e] Add sensor_uuid

## 0.5.5

  - manegron
    - [2df5efe] Fix lint
    - [3bac9af] Add snmp, redfish and ipmi sensors

## 0.5.4

  - vimesa
    - [08da7e8] Fixed distribution of sensors in a cluster

## 0.5.3

  - ljblancoredborder
    - [8013b94] exception control made on an autorefactor of failing function
    - [2c92b83] adding proxy_nodes which is actually an array of nodes

## 0.5.2

  - José Navarro en redBorder
    - [7c30950] bugfix/22360_Monitor_shows_hostname_instead_of_sensor_name_with_redborder-proxy_sensor (#41)

## 0.5.1

  - jnavarrorb
    - [b063ea0] Remove executable permissions on non-executable files

## 0.5.0

  - vimesa
    - [1db563d] Add SNMP v3

## 0.4.0

  - Rafael Gomez
    - [d5cda80] Removing redborder-postgresql service

## 0.3.1

  - Rafael Gomez
    - [fdc3909] Update http_endpoint format to use cdomain for dynamic URL construction

## 0.2.0

  - Miguel Negrón
    - [8a15ff7] Update defautl community string

## 0.1.1

  - Miguel Negrón
    - [65a6f7a] Add pre and postun to clean the cookbook

## 0.1.0

  - Daniel Castro
    - [1af6337] fix add flow sensors to manager
    - [2994471] add function to register sensors in proxy

## 0.0.10

  - Miguel Negrón
    - [c827e71] Merge pull request #22 from redBorder/bugfix/18354_device_sensors_not_in_config

## 0.9.0

  - Miguel Alvarez
    - [d89a1db] Fix sensor_name array invalid
    - [c47a755] Fix sensor name for monitor

## 0.0.8

  - Miguel Negrón
    - [7e61f36] Improvement/fix lint (#18)

## 0.0.7

  - nilsver
    - [deeb69f] deep copy of service hash

## 0.0.6

  - JuanSheba
    - [fafc747] Change rb_http_mode to Normal

## 0.0.5

  - nilsver
    - [7d2cce2] add check if user modifies a service
    - [5ca8c0e] improved check if services is enabled
  - Miguel Negrón
    - [81c805a] Update README.md
    - [7ff5e4a] Update rpm.yml
    - [8a61273] Update metadata.rb

## 0.0.1
-----
- [ejimenez] - Initial skel
