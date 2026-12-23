*** Keywords ***
Selected Cluster Type ${cluster_type}
  IF  "${cluster_type}" == "managed"
      Log    WARNING: cluster_type "managed" is deprecated; treating as "selfmanaged".    level=WARN    console=yes
      Log    The managed add-on was removed in RHOAI 3.x; RHOAI installs self-managed on any OCP cluster.    console=yes
      Set Suite Variable    ${cluster_type}    selfmanaged
  ELSE
      Set Suite Variable    ${cluster_type}    ${cluster_type}
  END
  Log  Cluster type: ${cluster_type}  console=yes
