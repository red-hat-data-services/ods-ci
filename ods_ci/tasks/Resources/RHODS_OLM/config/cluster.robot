*** Keywords ***
Selected Cluster Type ${cluster_type}
  Set Suite Variable  ${cluster_type}
  Log  Cluster type: ${cluster_type}  console=yes

Validate RHOAI Install Type
  [Documentation]  Validates that INSTALL_TYPE is a supported self-managed RHOAI delivery method
  ...              regardless of whether the underlying OpenShift cluster is self-managed or managed (ROSA/OSD).
  ...              Rejects the removed RHOAI Managed Service Addon and non-OpenShift cluster types (e.g. xKS).
  ${install_type} =  Get Variable Value  ${INSTALL_TYPE}  Cli
  ${ocp_cluster_type} =  Get Variable Value  ${cluster_type}  selfmanaged
  IF  $ocp_cluster_type not in ['selfmanaged', 'managed']
      FAIL  Unsupported cluster_type "${ocp_cluster_type}": RHOAI OLM tasks only support OpenShift clusters
  END
  IF  $install_type not in ['Cli', 'OperatorHub', 'Kustomize', 'Helm']
      FAIL  Unsupported INSTALL_TYPE "${install_type}": the RHOAI Managed Service (Addon) was removed in RHOAI 3.x; supported values are Cli, OperatorHub, Kustomize, Helm    # robocop: disable=line-too-long
  END
