*** Settings ***
Library    String
Library    Collections
Library    OpenShiftLibrary
Library    OperatingSystem
Resource   ../../../../tests/Resources/Page/Operators/ISVs.resource
Resource   ../../../../tests/Resources/Page/OCPDashboard/UserManagement/Groups.robot
Resource   ../../../../tests/Resources/OCP.resource


*** Variables ***
${DSC_NAME} =    default-dsc
${DSCI_NAME} =    default-dsci
@{COMPONENT_LIST} =    dashboard
...    maasportal
...    aipipelines
...    kserve
...    aigateway
...    kueue
...    ray
...    trainer
...    trustyai
...    workbenches
...    workbenchesv2
...    modelregistry
...    feastoperator
...    dataregistry
...    dataconnecthub
...    ogx
...    mlflowoperator
...    modelsasservice
...    sparkoperator
...    batchgateway
...    mcplifecycleoperator
# MaaS moved from kserve.modelsAsService to aigateway.modelsAsAService (ODH operator #3723)
&{NESTED_COMPONENT_TO_PARENT_COMPONENT}=    modelsasservice=aigateway    batchgateway=aigateway
...    workbenchesv2=workbenches    maasportal=dashboard
&{COMPONENT_TO_COMPONENT_NAME_IN_DSC}=    modelsasservice=modelsAsAService    batchgateway=batchGateway
...    workbenchesv2=workbenchesV2    maasportal=maasPortal
${LWS_OP_NAME}=    leader-worker-set
${LWS_OP_NS}=    openshift-lws-operator
${LWS_SUB_NAME}=    leader-worker-set
${LWS_CHANNEL_NAME}=  stable-v1.0
${OPENSHIFT_OPERATORS_NS}=    openshift-operators
${COMMUNITY_OPERATORS_NS}=    openshift-marketplace
${COMMUNITY_OPERATORS_CS}=    community-operators
${CLUSTER_OBS_OP_NAME}=  cluster-observability-operator
${CLUSTER_OBS_SUB_NAME}=  cluster-observability-operator
${CLUSTER_OBS_CHANNEL_NAME}=  stable
${CLUSTER_OBS_NS}=  openshift-cluster-observability-operator
${CMA_OP_NAME}=  openshift-custom-metrics-autoscaler-operator
${CMA_SUB_NAME}=  openshift-custom-metrics-autoscaler-operator
${CMA_NS}=  openshift-keda
${CMA_CHANNEL_NAME}=  stable
${TEMPO_OP_NAME}=  tempo-product
${TEMPO_SUB_NAME}=  tempo-operator
${TEMPO_CHANNEL_NAME}=  stable
${TEMPO_NS}=  openshift-tempo-operator
${TELEMETRY_OP_NAME}=  opentelemetry-product
${TELEMETRY_SUB_NAME}=  opentelemetry-operator
${TELEMETRY_CHANNEL_NAME}=  stable
${TELEMETRY_NS}=  openshift-opentelemetry-operator
${KUEUE_OP_NAME}=  kueue-operator
${KUEUE_SUB_NAME}=  kueue-operator
${KUEUE_CHANNEL_NAME}=  stable-v1.5
${KUEUE_NS}=  openshift-kueue-operator
${JOBSET_OP_NAME}=  job-set
${JOBSET_SUB_NAME}=  job-set
${JOBSET_CHANNEL_NAME}=  stable-v1.0
${JOBSET_NS}=  openshift-jobset-operator
${JOBSETOPERATOR_NAME}=  cluster
${AGENT_SANDBOX_OP_NAME}=  agent-sandbox-operator
${AGENT_SANDBOX_SUB_NAME}=  agent-sandbox-operator
${AGENT_SANDBOX_CHANNEL_NAME}=  preview-0.9
${AGENT_SANDBOX_NS}=  agent-sandbox-system
${KEYCLOAK_OP_NAME}=  keycloak-operator
${KEYCLOAK_SUB_NAME}=  keycloak-operator
${KEYCLOAK_CHANNEL_NAME}=  fast
${KEYCLOAK_OPERATOR_GROUP_NAME}=  keycloak-operator-group
${KEYCLOAK_OP_NS}=  keycloak-system
${CERT_MANAGER_OP_NAME}=  openshift-cert-manager-operator
${CERT_MANAGER_SUB_NAME}=  openshift-cert-manager-operator
${CERT_MANAGER_CHANNEL_NAME}=  stable-v1
${CERT_MANAGER_NS}=  cert-manager-operator
${CONNECTIVITY_LINK_OP_NAME}=  rhcl-operator
${CONNECTIVITY_LINK_SUB_NAME}=  rhcl-operator
${CONNECTIVITY_LINK_CHANNEL_NAME}=  stable-1.5
${CONNECTIVITY_LINK_STARTING_CSV}=  ${CONNECTIVITY_LINK_OP_NAME}.v1.5.1
${CONNECTIVITY_LINK_NS}=  kuadrant-system
${RHODS_CSV_DISPLAY}=    Red Hat OpenShift AI
${ODH_CSV_DISPLAY}=    Open Data Hub Operator
${DEFAULT_OPERATOR_NAMESPACE_RHOAI}=    redhat-ods-operator
${DEFAULT_OPERATOR_NAMESPACE_ODH}=    opendatahub-operators
${DEFAULT_APPLICATIONS_NAMESPACE_RHOAI}=    redhat-ods-applications
${DEFAULT_APPLICATIONS_NAMESPACE_ODH}=    opendatahub
${DEFAULT_WORKBENCHES_NAMESPACE_RHOAI}=    rhods-notebooks
${DEFAULT_WORKBENCHES_NAMESPACE_ODH}=    opendatahub
${DEFAULT_MODEL_REGISTRY_NAMESPACE_RHOAI}=    rhoai-model-registries
${DEFAULT_MODEL_REGISTRY_NAMESPACE_ODH}=    odh-model-registries
${CUSTOM_MANIFESTS}=    ${EMPTY}
${IS_NOT_PRESENT}=      1
${DSC_TEMPLATE}=    dsc_template.yml
${DSCI_TEMPLATE}=    dsci_template.yml
${CONFIG_ENV}=    ${EMPTY}
${NFS_OP_NAME}=    nfs-provisioner-operator
${NFS_OP_NS}=    openshift-operators
${NFS_SUB_NAME}=    nfs-provisioner-operator-sub
${NFS_CHANNEL_NAME}=    alpha
${RESOURCES_DIRPATH}=    tasks/Resources/Files
${OLM_INSTALL_GIT_REPO}=      ${EMPTY}
${OLM_INSTALL_GIT_REPO_BRANCH}=    main
${OLM_DIR}=                     rhodsolm
@{SUPPORTED_TEST_ENV}=          AWS   AWS_DIS   GCP   GCP_DIS   PSI   PSI_DIS   ROSA   IBM_CLOUD   IBM_MAPT
...                             CRC   AZURE   ROSA_HCP
${install_plan_approval}=       Manual
${GITOPS_DEFAULT_REPO_BRANCH}=    main
${GITOPS_DEFAULT_REPO}=    ${EMPTY}
${HELM_CUSTOM_VALUES_FILE}=    ${EMPTY}
@{HELM_SET_VALUES}=    @{EMPTY}
${COMPONENT_NAMES}=    ${EMPTY}

*** Keywords ***
Install RHODS
  [Arguments]  ${cluster_type}     ${image_url}     ${install_plan_approval}
  ...    ${rhoai_version}=${EMPTY}    ${is_upgrade}=False
  Log    Start installing RHOAI with:\n\- cluster type: ${cluster_type}\n\- image_url: ${image_url}\n\- update_channel: ${UPDATE_CHANNEL}    console=yes    #robocop:disable
  Log    \- rhoai_version: ${rhoai_version}\n\- is_upgrade: ${is_upgrade}\n\- install_plan_approval: ${install_plan_approval}\n\- CATALOG_SOURCE: ${CATALOG_SOURCE}   console=yes    #robocop:disable
  IF  "${cluster_type}" != "selfmanaged"
      FAIL    Unsupported cluster_type "${cluster_type}": only selfmanaged is supported since RHOAI 3.x
  END
  ${is_mapt_test_env} =    Evaluate    $TEST_ENV.endswith("_MAPT")
  IF    ${is_mapt_test_env}    Enable Cluster Monitoring For MAPT Environment
  Assign Vars According To Product
  ${enable_new_observability_stack} =    Is New Observability Stack Enabled
  ${install_keycloak_operator} =    Get Variable Value    ${INSTALL_KEYCLOAK_OPERATOR}    false
  ${install_keycloak_operator} =    Convert To Boolean    ${install_keycloak_operator}
  IF    ${install_keycloak_operator} and "${INSTALL_TYPE}" in ["Helm", "Kustomize"]
      Log To Console    INSTALL_KEYCLOAK_OPERATOR ignored for INSTALL_TYPE ${INSTALL_TYPE} (Cli and OperatorHub only)
  END
  IF  "${INSTALL_TYPE}" == "Helm"
    Parse Component Names For Helm Install
    Log To Console    Helm installation handles dependencies and operator together
  ELSE IF  "${INSTALL_TYPE}" == "Kustomize"
    Log To Console    Kustomize install method, installing dependencies via GitOps repo, operator via CLI
    Install RHOAI Dependencies With GitOps Repo    ${enable_new_observability_stack}
    ...    ${GITOPS_REPO_BRANCH}    ${GITOPS_REPO_URL}
  ELSE
    # Cli or OperatorHub - installs dependencies via CLI
    Install RHOAI Dependencies With CLI
    IF    ${enable_new_observability_stack}
            Install Observability Dependencies
    END
    IF    ${install_keycloak_operator}    Install Keycloak Operator Via Cli
  END
  Clone OLM Install Repo
  Configure Custom Namespaces
  IF   "${PRODUCT}" == "ODH" and "${UPDATE_CHANNEL}" != "odh-stable"
       ${csv_display_name} =    Set Variable    ${ODH_CSV_DISPLAY}
  ELSE
       ${csv_display_name} =    Set Variable    ${RHODS_CSV_DISPLAY}
  END
  IF   "${cluster_type}" == "selfmanaged"
      ${is_cli_install} =    Evaluate    "${INSTALL_TYPE}" in ["Cli", "Kustomize"]
      IF  "${TEST_ENV}" in "${SUPPORTED_TEST_ENV}" and ${is_cli_install}
          IF  "${is_upgrade}" == "False"
              Install RHODS In Self Managed Cluster Using CLI  ${image_url}
          ELSE
              Upgrade RHODS In Self Managed Cluster Using CLI  ${image_url}     ${rhoai_version}
          END
      ELSE IF  "${TEST_ENV}" in "${SUPPORTED_TEST_ENV}" and "${INSTALL_TYPE}" == "Helm"
             Install RHOAI In Self Managed Cluster Using Helm  ${enable_new_observability_stack}
             ...    ${GITOPS_REPO_BRANCH}    ${GITOPS_REPO_URL}    ${image_url}
      ELSE IF  "${TEST_ENV}" in "${SUPPORTED_TEST_ENV}" and "${INSTALL_TYPE}" == "OperatorHub"
          IF  "${is_upgrade}" == "False"
              ${file_path} =    Set Variable    tasks/Resources/RHODS_OLM/install/
              ${starting_csv} =  Set Variable    ""
              IF  "${rhoai_version}" != "${EMPTY}"
                  Log    Start installing "${OPERATOR_NAME}" with version: ${rhoai_version}    console=yes
                  ${starting_csv} =  Set Variable    ${OPERATOR_NAME}.${rhoai_version}
              END
              Log    rhoai_version is: "${rhoai_version}"    console=yes
              Log    OPERATOR_NAME is: "${OPERATOR_NAME}"    console=yes
              Log    starting_csv is: "${starting_csv}"    console=yes
              ${destination_file} =    Set Variable    ${file_path}cs_apply.yaml
              Copy File    source=${file_path}cs_template.yaml    destination=${destination_file}
              Run    sed -i'' -e 's/<CATALOG_SOURCE>/${CATALOG_SOURCE}/' ${destination_file}
              Run    sed -i'' -e 's/<OPERATOR_NAME>/${OPERATOR_NAME}/' ${destination_file}
              Run    sed -i'' -e 's/<OPERATOR_NAMESPACE>/${OPERATOR_NAMESPACE}/' ${destination_file}
              Run    sed -i'' -e 's/<UPDATE_CHANNEL>/${UPDATE_CHANNEL}/' ${destination_file}
              Run    sed -i'' -e 's/<STARTING_CSV>/${starting_csv}/' ${destination_file}
              Run    sed -i'' -e 's/<INSTALL_PLAN_APPROVAL>/${install_plan_approval}/' ${destination_file}
              Oc Apply   kind=List   src=${destination_file}
              Remove File    ${destination_file}
          ELSE
              Set Subscription Update Channel    ${OPERATOR_NAMESPACE}    ${UPDATE_CHANNEL}    ${OPERATOR_NAME}
          END
          Wait For Installplan And Approve It    ${OPERATOR_NAMESPACE}    ${OPERATOR_NAME}    ${OPERATOR_SUBSCRIPTION_NAME}    ${rhoai_version}    #robocop:disable
      ELSE
           FAIL    Provided test environment and install type is not supported
      END
  END
  Wait Until Csv Is Ready    display_name=${csv_display_name}    operators_namespace=${OPERATOR_NAMESPACE}
  # Approve any pending installplans for transitive OLM dependencies (e.g. ServiceMesh)
  Approve All Pending Installplans    openshift-operators
  IF  "${is_upgrade}" == "False"
      Add StartingCSV To Subscription
  END

Enable Cluster Monitoring For MAPT Environment
  [Documentation]    Enables cluster monitoring before RHOAI installation on MAPT test environments.
  ${rc}    ${output} =    Run And Return Rc And Output
  ...    bash ${EXECDIR}/tasks/Resources/RHODS_OLM/install/enable-monitoring.sh
  Log    ${output}    console=yes
  Should Be Equal As Integers    ${rc}    ${0}    msg=Failed to enable cluster monitoring

Add StartingCSV To Subscription
    [Documentation]    Retrieves current RHOAI version from subscription status and add
    ...                startingCSV field in the subscription only if it is empty.
    ...                Needed for post-upgrade test suites to identify which RHOAI version
    ...                was installed before upgrading
    ${current_starting_csv} =    Run And Return Rc And Output    oc get subscription ${OPERATOR_SUBSCRIPTION_NAME} -n ${OPERATOR_NAMESPACE} -o jsonpath='{.spec.startingCSV}'    #robocop:disable
    Log    Current startingCSV field: ${current_starting_csv}[1]    console=yes
    IF    "${current_starting_csv}[1]" == ""
        Log    StartingCSV field is empty, patching ODH/RHOAI subscription to add startingCSV field    console=yes
        ${rc}    ${out} =    Run And Return Rc And Output    sh tasks/Resources/RHODS_OLM/install/add_starting_csv.sh
        Log    ${out}    console=yes
        Run Keyword And Continue On Failure    Should Be Equal As Numbers    ${rc}    ${0}
        IF    ${rc} != ${0}
            Log    Unable to add startingCSV after RHOAI operator installation.\nCheck the cluster please    console=yes
            ...    level=ERROR
        END
    ELSE
        Log    StartingCSV field already exists: ${current_starting_csv}[1], skipping patch    console=yes
    END

Parse Component Names For Helm Install
    [Documentation]    Parses COMPONENT_NAMES string (received from Jenkins job) for Helm install method.
    ...                Converts COMPONENT_NAMES to HELM_SET_VALUES list for Helm.
    ...                Format: "componentName:managementState,componentName:managementState"
    ...                Example: "dashboard:Managed,workbenches:Removed,feastoperator:Managed"
    IF    "${COMPONENT_NAMES}" == "${EMPTY}"
        Log To Console    COMPONENT_NAMES not set, will use defaults from Helm chart values
        RETURN
    END
    Log To Console    Parsing COMPONENT_NAMES: ${COMPONENT_NAMES}

    ${helm_values} =    Create List

    # Get individual componentName:managementState pairs
    @{pairs} =    Split String    ${COMPONENT_NAMES}    separator=,
    FOR    ${pair}    IN    @{pairs}
        ${pair} =    Strip String    ${pair}
        IF    "${pair}" == "${EMPTY}"    CONTINUE

        # Get component name and its managementState
        @{parts} =    Split String    ${pair}    separator=:    max_split=1
        ${len} =    Get Length    ${parts}
        IF    ${len} != 2
            Log To Console    WARNING: Invalid format '${pair}', expected 'component:state', skipping
            CONTINUE
        END
        ${component} =    Strip String    ${parts}[0]
        ${state} =    Strip String    ${parts}[1]

        # workbenches.workbenchesV2.managementState is Managed or Removed. An omitted value
        # stays null in the Helm chart so the profile default (Removed) is used.
        IF    "${component}" == "workbenchesv2"
            ${v2_ok} =    Evaluate    "${state}" in ("Managed", "Removed")
            IF    not ${v2_ok}
                Fail    workbenches.workbenchesV2.managementState must be Managed or Removed, got: ${state}
            END
        ELSE IF    "${component}" == "maasportal"
            # dashboard.maasPortal.managementState is Managed or Removed.
            ${portal_ok} =    Evaluate    "${state}" in ("Managed", "Removed")
            IF    not ${portal_ok}
                Fail    dashboard.maasPortal.managementState must be Managed or Removed, got: ${state}
            END
        ELSE
            @{valid_states} =    Create List    Managed    Removed    Unmanaged
            ${is_valid} =    Evaluate    "${state}" in ${valid_states}
            IF    not ${is_valid}
                Log To Console    WARNING: Invalid state '${state}' for component '${component}', skipping
                CONTINUE
            END
        END

        # For Helm install method, convert each parsed key-value pair to the expected Helm chart path
        # and collect them into a list
        ${helm_path} =    Get Helm Path For Component    ${component}
        IF    "${helm_path}" != "${EMPTY}"
            Append To List    ${helm_values}    ${helm_path}=${state}
        END

        Log To Console    Parsed component: ${component} -> ${state}
    END

    Set Global Variable    @{HELM_SET_VALUES}    @{helm_values}
    Log To Console    HELM_SET_VALUES list: @{HELM_SET_VALUES}

Get Helm Path For Component
    [Documentation]    Maps component name to Helm chart path for managementState.
    ...                Returns empty string for unknown components.
    [Arguments]    ${component}

    # Handling of special component cases:
    # 1. modelsasservice is nested under aigateway (was kserve prior to ODH 3.5 / operator #3723)
    IF    "${component}" == "modelsasservice"
        RETURN    components.aigateway.dsc.modelsAsAService.managementState
    END
    # 2. batchgateway is nested under aigateway
    IF    "${component}" == "batchgateway"
        RETURN    components.aigateway.dsc.batchGateway.managementState
    END
    # Feature Store and Data Registry are capabilities nested under the Data module.
    IF    "${component}" == "feastoperator"
        RETURN    components.data.dsc.featureStore.managementState
    END
    IF    "${component}" == "dataregistry"
        RETURN    components.data.dsc.dataRegistry.managementState
    END
    IF    "${component}" == "dataconnecthub"
        RETURN    components.data.dsc.dataConnectHub.managementState
    END
    # workbenchesV2 is nested under workbenches. Leave the Helm value unset when
    # workbenchesv2 is absent from COMPONENT_NAMES so the chart default applies.
    IF    "${component}" == "workbenchesv2"
        RETURN    components.workbenches.dsc.workbenchesV2.managementState
    END
    # No Helm value is set for maasPortal: the chart rejects dashboard.dsc.maasPortal next to the
    # components.dashboard.dsc.managementState value used for the dashboard entry. When COMPONENTS.maasportal
    # is set, the DataScienceCluster apply in installation verification (Apply MaaS Portal To DSC Yaml)
    # still writes the field.
    IF    "${component}" == "maasportal"
        Log To Console    WARNING: No Helm value for maasportal; the DSC apply after install uses COMPONENTS.maasportal
        RETURN    ${EMPTY}
    END

    # Handling of standard component cases:
    ${is_known} =    Evaluate    "${component}" in ${COMPONENT_LIST}
    IF    ${is_known}
        RETURN    components.${component}.dsc.managementState
    END

    Log To Console    WARNING: Unknown component '${component}', no Helm path mapping available
    RETURN    ${EMPTY}

Verify RHODS Installation
  IF  "${cluster_type}" != "selfmanaged"
      FAIL    Unsupported cluster_type "${cluster_type}": the managed service was removed in RHOAI 3.x
  END

  IF    "${UPDATE_CHANNEL}" == "odh-stable"
      Set Global Variable    ${DASHBOARD_APP_NAME}    rhods-dashboard
  ELSE
      Set Global Variable    ${DASHBOARD_APP_NAME}    ${PRODUCT.lower()}-dashboard
  END

  Log    Verifying RHODS installation    console=yes
  Log    Waiting for all RHODS resources to be up and running    console=yes
  Wait For Deployment Replica To Be Ready    namespace=${OPERATOR_NAMESPACE}
  ...    label_selector=name=${OPERATOR_NAME_LABEL}    timeout=2000s
  Wait For Pods Status  namespace=${OPERATOR_NAMESPACE}  timeout=1200
  Log  Verified ${OPERATOR_NAMESPACE}  console=yes

  ${enable_new_observability_stack} =    Is New Observability Stack Enabled

  IF  "${APPLICATIONS_NAMESPACE}" != "${DEFAULT_APPLICATIONS_NAMESPACE_RHOAI}" and "${APPLICATIONS_NAMESPACE}" != "${DEFAULT_APPLICATIONS_NAMESPACE_ODH}"    #robocop:disable
    Create DSCI With Custom Namespaces
  ELSE IF   "${UPDATE_CHANNEL}" != "odh-nightlies" and "${UPDATE_CHANNEL}" != "odh-stable" and "${PRODUCT}" == "ODH"    #robocop:disable
    # this case is to handle ODH community, which needs to create the DSCI
    Apply DSCInitialization CustomResource    dsci_name=${DSCI_NAME}
    Wait For DSCInitialization CustomResource To Be Ready
  END
  Wait Until Keyword Succeeds    6 min    0 sec
  ...    Is Resource Present    DSCInitialization    ${DSCI_NAME}
  ...    ${OPERATOR_NAMESPACE}      ${IS_PRESENT}
  Wait Until Keyword Succeeds    6 min    0 sec
  ...    Is Resource Present    Auth    auth
  ...    ${OPERATOR_NAMESPACE}      ${IS_PRESENT}
  Wait Until Keyword Succeeds    6 min    0 sec
  ...    Is Resource Present    GatewayConfig    default-gateway
  ...    ${OPERATOR_NAMESPACE}      ${IS_PRESENT}
  Wait Until Keyword Succeeds    6 min    0 sec
  ...    Is Resource Present    HardwareProfile    default-profile
  ...    ${APPLICATIONS_NAMESPACE}      ${IS_PRESENT}
  IF    ${enable_new_observability_stack}
      Patch DSCInitialization With Monitoring Info
  END
  Apply DataScienceCluster CustomResource    dsc_name=${DSC_NAME}

  IF  "${CLUSTER_AUTH}" == "oidc"
      Patch GatewayConfig With OIDC Info
      Configure OIDC Auth CR Groups
  END

  ${workbenches} =    Is Component Enabled    workbenches    ${DSC_NAME}
  IF    "${workbenches}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app=notebook-controller
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app=odh-notebook-controller
    Oc Get  kind=Namespace  field_selector=metadata.name=${NOTEBOOKS_NAMESPACE}
    Log  Verified Notebooks NS: ${NOTEBOOKS_NAMESPACE}
  END

  ${workbenchesv2} =    Is Nested Component Enabled    workbenches    workbenchesV2    ${DSC_NAME}
  IF    "${workbenchesv2}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app=workspaces-controller
  END

  ${aipipelines} =    Is Component Enabled    aipipelines    ${DSC_NAME}
  IF    "${aipipelines}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=data-science-pipelines-operator
  END

  ${kserve} =    Is Component Enabled    kserve    ${DSC_NAME}
  IF    "${kserve}" == "true"
    Configure Gateway API
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app=odh-model-controller    timeout=400s
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=control-plane=kserve-controller-manager
  END

  ${kueue} =     Is Component Enabled     kueue    ${DSC_NAME}
  IF    "${kueue}" == "true"
    ${kueue_state}=    Get DSC Component State    ${DSC_NAME}    kueue    ${OPERATOR_NAMESPACE}
    IF    "${kueue_state}" == "Managed"
        Fail    msg=Kueue Managed mode is not supported on ODH/RHOAI 3.0+
    END
    Wait For Deployment Replica To Be Ready    namespace=${KUEUE_NS}
    ...    label_selector=app.kubernetes.io/name=kueue
  END

  ${ray} =     Is Component Enabled     ray    ${DSC_NAME}
  IF    "${ray}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=kuberay
  END

  ${trustyai} =    Is Component Enabled    trustyai    ${DSC_NAME}
  IF    "${trustyai}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/part-of=trustyai
  END

  ${modelregistry} =    Is Component Enabled    modelregistry    ${DSC_NAME}
  IF    "${modelregistry}" == "true"
    # 3.6+ deploys AI Hub (and catalog on some overlays) instead of model-registry-operator.
    # Wait for whichever controllers the operator actually created.
    ${legacy_mr} =    Wait For Deployment Replica If Present    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=control-plane=model-registry-operator    timeout=400s
    ${aihub} =    Wait For Deployment Replica If Present    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=control-plane=aihub-controller-manager    timeout=400s
    ${catalog} =    Wait For Deployment Replica If Present    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=control-plane=catalog-controller-manager    timeout=400s
    IF    not ${legacy_mr} and not ${aihub} and not ${catalog}
        Fail    msg=modelregistry is Managed but no MR/AIHub/catalog controller Deployment was found
    END
  END

  ${trainer} =     Is Component Enabled    trainer    ${DSC_NAME}
  IF     "${trainer}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=trainer
  END

  ${dataregistry} =    Is Component Enabled    dataregistry    ${DSC_NAME}
  ${feastoperator} =    Is Component Enabled    feastoperator    ${DSC_NAME}
  IF    "${feastoperator}" == "true" or "${dataregistry}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/part-of=feastoperator
  END

  ${dataconnecthub} =    Is Component Enabled    dataconnecthub    ${DSC_NAME}
  IF    "${dataconnecthub}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=dc-controller
  END

  ${ogx} =     Is Component Enabled    ogx    ${DSC_NAME}
  IF    "${ogx}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=ogx-k8s-operator
  END

  ${mlflowoperator} =    Is Component Enabled    mlflowoperator    ${DSC_NAME}
  IF    "${mlflowoperator}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=mlflow-operator
  END

  ${sparkoperator} =    Is Component Enabled    sparkoperator    ${DSC_NAME}
  IF    "${sparkoperator}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=spark-operator
  END

  ${mcplifecycleoperator} =    Is Component Enabled    mcplifecycleoperator    ${DSC_NAME}
  IF    "${mcplifecycleoperator}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=mcp-lifecycle-module-operator
  END

  # AIGateway parent must be ready before nested MaaS / BatchGateway (AGO deploys them).
  ${aigateway} =    Is Component Enabled    aigateway    ${DSC_NAME}
  IF    "${aigateway}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=ai-gateway-operator
  END

  ${modelsasservice} =    Is Nested Component Enabled    aigateway    modelsAsAService    ${DSC_NAME}
  IF    "${modelsasservice}" == "true"
    # Prefer control-plane=maas-controller (AGO manager.yaml); part-of varies by platform overlay
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=control-plane=maas-controller
  END

  ${batchgateway} =    Is Nested Component Enabled    aigateway    batchGateway    ${DSC_NAME}
  IF    "${batchgateway}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app.kubernetes.io/name=llm-d-batch-gateway-operator
  END

  ${dashboard} =    Is Component Enabled    dashboard    ${DSC_NAME}
  IF    "${dashboard}" == "true"
    Wait For Deployment Replica To Be Ready    namespace=${APPLICATIONS_NAMESPACE}
    ...    label_selector=app=${DASHBOARD_APP_NAME}
    IF  "${PRODUCT}" == "ODH"
        #This line of code is strictly used for the exploratory cluster to accommodate UI/UX team requests
        Add UI Admin Group To Dashboard Admin
    END
    IF  "${CLUSTER_AUTH}" == "oidc"
        Configure OIDC Dashboard Groups
    END
  END

  ${maasportal} =    Is Nested Component Enabled    dashboard    maasPortal    ${DSC_NAME}
  IF    "${maasportal}" == "true"    Wait For MaaS Portal To Be Available

  IF    "${dashboard}" == "true" or "${workbenches}" == "true" or "${aipipelines}" == "true" or "${kserve}" == "true" or "${kueue}" == "true" or "${ray}" == "true" or "${trustyai}" == "true" or "${modelregistry}" == "true" or "${sparkoperator}" == "true" or "${aigateway}" == "true" or "${batchgateway}" == "true" or "${mcplifecycleoperator}" == "true" or "${dataregistry}" == "true" or "${dataconnecthub}" == "true" or "${maasportal}" == "true"    # robocop: disable
      Log To Console    Waiting for pod status in ${APPLICATIONS_NAMESPACE}
      Wait For Pods Status  namespace=${APPLICATIONS_NAMESPACE}  timeout=600
      Log  Verified Applications NS: ${APPLICATIONS_NAMESPACE}  console=yes
  END


Verify Builds In Application Namespace
  Log  Verifying Builds  console=yes
  Wait Until Keyword Succeeds  45 min  15 s  Verify Builds Number  7
  Wait Until Keyword Succeeds  45 min  15 s  Verify Builds Status  Complete
  Log  Builds Verified  console=yes

Clone OLM Install Repo
  [Documentation]   Clone OLM git repo and checkout ${OLM_INSTALL_GIT_REPO_BRANCH}
  ${status} =   Run Keyword And Return Status    Directory Should Exist   ${EXECDIR}/${OLM_DIR}
  IF    ${status}
      Log    The directory ${EXECDIR}/${OLM_DIR} already exists, checking out branch ${OLM_INSTALL_GIT_REPO_BRANCH}.    console=yes    #robocop:disable
      ${return_code}    ${output} =    Run And Return Rc And Output    cd ${EXECDIR}/${OLM_DIR} && (git checkout ${OLM_INSTALL_GIT_REPO_BRANCH} || git checkout -B ${OLM_INSTALL_GIT_REPO_BRANCH} origin/${OLM_INSTALL_GIT_REPO_BRANCH})    #robocop:disable
      Log    ${output}    console=yes
      Should Be Equal As Integers   ${return_code}   0
  ELSE
      Log    Cloning OLM git repo and checking out branch ${OLM_INSTALL_GIT_REPO_BRANCH}.    console=yes
      ${return_code}    ${output} =    Run And Return Rc And Output    git clone --branch ${OLM_INSTALL_GIT_REPO_BRANCH} ${OLM_INSTALL_GIT_REPO} ${EXECDIR}/${OLM_DIR}    #robocop:disable
      Log    ${output}    console=yes
      Should Be Equal As Integers   ${return_code}   0
  END

Install RHODS In Self Managed Cluster Using CLI
  [Documentation]   Install rhods on self managed cluster using cli
  [Arguments]     ${image_url}    ${config_env}=${CONFIG_ENV}
  ${return_code} =    Run And Watch Command
  ...    cd ${EXECDIR}/${OLM_DIR} && ./setup.sh -t operator -u ${UPDATE_CHANNEL} -i ${image_url} -n ${OPERATOR_NAME} -p ${OPERATOR_NAMESPACE} ${CONFIG_ENV}    # robocop: disable
  ...    timeout=20 min
  Should Be Equal As Integers   ${return_code}   0   msg=Error detected while installing RHODS

Upgrade RHODS In Self Managed Cluster Using CLI
  [Documentation]   Upgrade RHODS on self managed cluster using CLI by applying new catalog source
  [Arguments]     ${image_url}     ${rhoai_version}
  Log    Starting RHODS upgrade with image: ${image_url}    console=yes
  Log    Update channel: ${UPDATE_CHANNEL}    console=yes

  Set Subscription Install Plan Approval    ${OPERATOR_NAMESPACE}    Manual    ${OPERATOR_SUBSCRIPTION_NAME}
  Set Subscription Update Channel    ${OPERATOR_NAMESPACE}    ${UPDATE_CHANNEL}    ${OPERATOR_SUBSCRIPTION_NAME}
  Set Catalog Source Image    ${image_url}    cs_name=${CATALOG_SOURCE}
  Wait For Installplan And Approve It    ${OPERATOR_NAMESPACE}    ${OPERATOR_NAME}    ${OPERATOR_SUBSCRIPTION_NAME}    ${rhoai_version}    #robocop:disable

Create Custom CatalogSource If Not Present
  [Documentation]    Creates a CatalogSource in a given namespace (default openshift-marketplace) if it doesn't already exist.
  ...    Requires image_url to build the CatalogSource from an index image.
  [Arguments]    ${catalog_source_name}    ${image_url}    ${namespace}=openshift-marketplace
  ${rc}    ${_} =    Run And Return Rc And Output
  ...    oc get catalogsource ${catalog_source_name} -n ${namespace} --no-headers 2>/dev/null
  IF    ${rc} == 0
      Log To Console    CatalogSource '${catalog_source_name}' already exists in namespace '${namespace}'
      RETURN
  END

  IF    "${image_url}" == "${EMPTY}"
      Fail    Custom CatalogSource '${catalog_source_name}' not found and no image_url provided to create it
  END

  Log To Console    Creating CatalogSource '${catalog_source_name}' with image '${image_url}' in namespace '${namespace}'
  ${template_path} =    Set Variable    tasks/Resources/RHODS_OLM/install/catalogsource_template.yaml
  ${output_path} =    Set Variable    ${EXECDIR}/catalogsource_apply.yaml
  ${template_data} =    Get File    ${template_path}
  ${output_data} =    Replace Variables    ${template_data}
  Create File    ${output_path}    ${output_data}

  ${rc}    ${output} =    Run And Return Rc And Output    oc apply -f ${output_path}
  Remove File    ${output_path}
  Should Be Equal As Integers    ${rc}    0    msg=Failed to create CatalogSource '${catalog_source_name}': ${output}

  Wait for Catalog To Be Ready    namespace=${namespace}    catalog_name=${catalog_source_name}

Install RHOAI In Self Managed Cluster Using Helm
  [Documentation]   Install ODH/RHOAI using Helm on a self-managed cluster, including its dependencies
  ...
  ...   Optional variables that can be set to customize Helm installation:
  ...   - ${HELM_CUSTOM_VALUES_FILE}: Path to additional Helm values file to override the default chart
  ...   - @{HELM_SET_VALUES}: List of key=value pairs for Helm --set flags, applied after the custom values file if used
  ...   - ${GITOPS_REPO_BRANCH}: GitOps repository branch (uses ${GITOPS_DEFAULT_REPO_BRANCH} if not set)
  ...   - ${GITOPS_REPO_URL}: Custom GitOps repository URL (uses ${GITOPS_DEFAULT_REPO} if not set)
  [Arguments]     ${enable_monitoring}=${TRUE}
  ...    ${gitops_branch}=${GITOPS_DEFAULT_REPO_BRANCH}
  ...    ${gitops_repo}=${GITOPS_DEFAULT_REPO}
  ...    ${image_url}=${EMPTY}
  Log To Console    Installing ${PRODUCT} using Helm method
  ${operator_type} =    Set Variable If    "${PRODUCT}" == "ODH"    odh    rhoai
  Log To Console    Operator type for Helm: ${operator_type}

  ${catalog_source} =    Get Variable Value    ${CATALOG_SOURCE}    ${EMPTY}

  ${notebooks_ns} =    Get Variable Value    ${NOTEBOOKS_NAMESPACE}    ${EMPTY}
  IF    "${notebooks_ns}" == "${EMPTY}"
      ${notebooks_ns} =    Set Variable If    "${operator_type}" == "odh"
      ...    ${DEFAULT_WORKBENCHES_NAMESPACE_ODH}    ${DEFAULT_WORKBENCHES_NAMESPACE_RHOAI}
  END

  ${model_registry_ns} =    Get Variable Value    ${MODEL_REGISTRY_NAMESPACE}    ${EMPTY}
  IF    "${model_registry_ns}" == "${EMPTY}"
      ${model_registry_ns} =    Set Variable If    "${operator_type}" == "odh"
      ...    ${DEFAULT_MODEL_REGISTRY_NAMESPACE_ODH}    ${DEFAULT_MODEL_REGISTRY_NAMESPACE_RHOAI}
  END

  ${monitoring_flag} =    Set Variable If    not ${enable_monitoring}    -M    ${EMPTY}
  ${branch_flag} =    Set Variable If    "${gitops_branch}" != "${EMPTY}"    -b ${gitops_branch}    ${EMPTY}
  ${repo_flag} =    Set Variable If    "${gitops_repo}" != "${EMPTY}"    -r ${gitops_repo}    ${EMPTY}
  ${values_file_flag} =    Set Variable If    "${HELM_CUSTOM_VALUES_FILE}" != "${EMPTY}"    -f ${HELM_CUSTOM_VALUES_FILE}    ${EMPTY}

  ${set_values_flags} =    Set Variable    ${EMPTY}
  FOR    ${set_value}    IN    @{HELM_SET_VALUES}
      ${set_values_flags} =    Set Variable    ${set_values_flags} -s ${set_value}
  END

  # this ensures that the following namespaces/subscription name will match
  ${required_helm_operator_flags} =    Catenate
  ...    -s operator.${operator_type}.applicationsNamespace=${APPLICATIONS_NAMESPACE}
  ...    -s operator.${operator_type}.monitoringNamespace=${MONITORING_NAMESPACE}
  ...    -s operator.${operator_type}.olm.namespace=${OPERATOR_NAMESPACE}
  ...    -s operator.${operator_type}.olm.name=${OPERATOR_NAME}
  ...    -s components.workbenches.dsc.workbenchNamespace=${notebooks_ns}
  ...    -s components.modelregistry.dsc.registriesNamespace=${model_registry_ns}

  # Create custom CatalogSource and set olm.source if a custom catalog is specified
  IF    "${catalog_source}" != "${EMPTY}"
      IF    "${image_url}" != "${EMPTY}"
          Create Custom CatalogSource If Not Present    ${catalog_source}    ${image_url}
      END
      ${required_helm_operator_flags} =    Catenate
      ...    ${required_helm_operator_flags}
      ...    -s operator.${operator_type}.olm.source=${catalog_source}
  END

  # Log configuration
  IF    not ${enable_monitoring}
      ${monitoring_dependencies_state} =    Set Variable    Skipped
  ELSE
      ${monitoring_dependencies_state} =    Set Variable    Enabled
  END
  Log To Console    Monitoring dependencies: ${monitoring_dependencies_state}

  IF    "${gitops_branch}" != "${EMPTY}"
      Log To Console    Using GitOps repo branch: ${gitops_branch}
  END
  IF    "${gitops_repo}" != "${EMPTY}"
      Log To Console    Using custom GitOps repo: ${gitops_repo}
  END
  IF    "${HELM_CUSTOM_VALUES_FILE}" != "${EMPTY}"
      Log To Console    Using custom values file: ${HELM_CUSTOM_VALUES_FILE}
  END
  IF    @{HELM_SET_VALUES}
      Log To Console    Custom Helm values: @{HELM_SET_VALUES}
  END
  IF    "${catalog_source}" != "${EMPTY}"
      Log To Console    Using CatalogSource: ${catalog_source}
  END
  Log To Console    Enforcing Helm operator values: applicationsNamespace=${APPLICATIONS_NAMESPACE}, monitoringNamespace=${MONITORING_NAMESPACE}, operatorNamespace=${OPERATOR_NAMESPACE}, operatorSubscriptionName=${OPERATOR_NAME}, notebooksNamespace=${notebooks_ns}, modelRegistryNamespace=${model_registry_ns}

  ${return_code} =    Run And Watch Command
  ...    cd ${EXECDIR}/${OLM_DIR} && ./setup-helm.sh -o ${operator_type} ${monitoring_flag} ${repo_flag} ${branch_flag} ${values_file_flag} ${set_values_flags} ${required_helm_operator_flags}
  ...    timeout=20 min
  Should Be Equal As Integers   ${return_code}   0   msg=Error detected while installing ${PRODUCT} with Helm

Wait For Pods Numbers
  [Documentation]   Wait for number of pod during installation
  [Arguments]     ${count}     ${namespace}     ${label_selector}    ${timeout}
  ${status}   Set Variable   False
  FOR    ${counter}    IN RANGE   ${timeout}
         ${return_code}    ${output}    Run And Return Rc And Output   oc get pod -n ${namespace} -l ${label_selector} | tail -n +2 | wc -l
         IF    ${output} == ${count}
               ${status}  Set Variable  True
               Log To Console  pods ${label_selector} created
               BREAK
         END
         Sleep    1 sec
  END
  IF    '${status}' == 'False'
        Run Keyword And Continue On Failure    FAIL    Timeout- ${output} pods found with the label selector ${label_selector} in ${namespace} namespace
  END

Apply DSCInitialization CustomResource
    [Documentation]
    [Arguments]        ${dsci_name}=${DSCI_NAME}    ${dsci_template}=${DSCI_TEMPLATE}
    ${enable_new_observability_stack} =    Is New Observability Stack Enabled
    ${return_code}    ${output} =    Run And Return Rc And Output    oc get DSCInitialization --output json | jq -j '.items | length'
    Log To Console    output : ${output}, return_code : ${return_code}
    IF  ${output} != 0
        Log to Console    Skip creation of DSCInitialization because its already created by the operator
        IF    ${enable_new_observability_stack}
                Patch DSCInitialization With Monitoring Info
        END
        RETURN
    END
    ${file_path} =    Set Variable    tasks/Resources/Files/
    Log to Console    Requested Configuration:
    Create DSCInitialization CustomResource Using Test Variables
    ...    dsci_name=${dsci_name}
    ...    dsci_template=${dsci_template}
    ${yml} =    Get File    ${file_path}dsci_apply.yml
    Log To Console    Applying DSCI yaml
    Log To Console    ${yml}
    ${return_code}    ${output} =    Run And Return Rc And Output    oc apply -f ${file_path}dsci_apply.yml
    Log To Console    ${output}
    Should Be Equal As Integers  ${return_code}  0  msg=Error detected while applying DSCI CR
    Remove File    ${file_path}dsci_apply.yml
    IF    ${enable_new_observability_stack}
                Patch DSCInitialization With Monitoring Info
    END

Create DSCInitialization CustomResource Using Test Variables
    [Documentation]
    [Arguments]    ${dsci_name}=${DSCI_NAME}    ${dsci_template}=${DSCI_TEMPLATE}
    ${file_path} =    Set Variable    tasks/Resources/Files/
    Copy File    source=${file_path}${dsci_template}    destination=${file_path}dsci_apply.yml
    Run    sed -i'' -e 's/<dsci_name>/${dsci_name}/' ${file_path}dsci_apply.yml
    Run    sed -i'' -e 's/<application_namespace>/${APPLICATIONS_NAMESPACE}/' ${file_path}dsci_apply.yml
    Run    sed -i'' -e 's/<monitoring_namespace>/${MONITORING_NAMESPACE}/' ${file_path}dsci_apply.yml

Patch DSCInitialization With Monitoring Info
    [Documentation]  Patches the DSCInitialization with the Monitoring info if the new obs stack is being used
    ${file_path} =    Set Variable    tasks/Resources/Files/
    ${rc}   ${output}=    Run And Return Rc And Output
    ...         oc patch DSCInitialization/default-dsci -n ${OPERATOR_NAMESPACE} --patch-file="${file_path}monitoring-patch-payload.json" --type merge    #robocop:disable
    Should Be Equal    "${rc}"    "0"   msg=${output}
    Recover Monitoring If CertManager Was Not Ready

Recover Monitoring If CertManager Was Not Ready
    [Documentation]    After enabling monitoring in the DSCI, checks the ProvisioningSucceeded condition.
    ...    If it reports that cert-manager is not available, waits for the CertManager deployments
    ...    to be available, restarts the OpenTelemetry operator webhook pods and waits for the
    ...    monitoring stack to become ready.
    [Arguments]    ${timeout}=10 min
    ${status}    ${result} =    Run Keyword And Ignore Error
    ...    Wait Until Keyword Succeeds    ${timeout}    10 sec    Get Settled DSCI Provisioning State
    IF    $status == "FAIL"
        Log To Console    DSCI ProvisioningSucceeded did not settle within ${timeout}, skipping cert-manager recovery
        RETURN
    END
    IF    $result == "ready"    RETURN
    Log To Console    DSCI reports cert-manager is not available, waiting for CertManager to be ready
    Wait For CertManager Deployments To Be Available
    Restart OpenTelemetry Webhook Pods
    Wait Until Keyword Succeeds    ${timeout}    10 sec    Wait For Monitoring To Recover

Wait For Monitoring To Recover
    [Documentation]    Fails unless the DSCI and the Monitoring CR settle as ready. Get Settled DSCI
    ...    Provisioning State returns the cert-manager state instead of failing, so it cannot be used
    ...    directly with Wait Until Keyword Succeeds.
    ${state} =    Get Settled DSCI Provisioning State
    IF    $state != "ready"
        FAIL    Monitoring did not recover after restarting the OpenTelemetry webhook pods: state=${state}
    END

Get Settled DSCI Provisioning State
    [Documentation]    Returns "certmanager" if the DSCI ProvisioningSucceeded message reports that cert-manager
    ...    is not available, or "ready" if the DSCI ProvisioningSucceeded is True and the Monitoring CR
    ...    reflects the monitoring configuration requested in the DSCI and reports ProvisioningSucceeded=True
    ...    for its own current generation. The DSCI conditions carry no observedGeneration, so a True left
    ...    over from before the monitoring patch would otherwise look ready. Fails otherwise so callers can retry.
    ${expected_error} =    Set Variable
    ...    mTLS is enabled with useCertManager but cert-manager is not available
    ${state}    ${message} =    Get DSCI Provisioning Condition
    IF    $expected_error in $message    RETURN    certmanager
    ${reflected} =    Monitoring CR Reflects DSCI Config
    ${generation}    ${observed}    ${mon_state} =    Get Monitoring CR Provisioning State
    ${is_current} =    Evaluate    $observed == $generation and $mon_state == "True"
    IF    $state == "True" and $reflected and $is_current    RETURN    ready
    FAIL    Monitoring config is not reconciled yet: DSCI state=${state}, config reflected=${reflected},
    ...    Monitoring generation=${generation}, observedGeneration=${observed}, state=${mon_state}

Get DSCI Provisioning Condition
    [Documentation]    Returns the status and message of the DSCI ProvisioningSucceeded condition.
    ${condition} =    Set Variable    .status.conditions[?(@.type=="ProvisioningSucceeded")]
    ${rc}    ${out} =    Run And Return Rc And Output
    ...    oc get DSCInitialization default-dsci -o jsonpath='{${condition}.status}|{${condition}.message}'
    Should Be Equal As Integers    ${rc}    0    msg=${out}
    ${state}    ${message} =    Split String    ${out}    separator=|    max_split=1
    RETURN    ${state}    ${message}

Get Monitoring CR Provisioning State
    [Documentation]    Returns the Monitoring CR metadata.generation and the observedGeneration and status
    ...    of its ProvisioningSucceeded condition (empty if not set yet).
    ${condition} =    Set Variable    .status.conditions[?(@.type=="ProvisioningSucceeded")]
    ${monitoring_cr} =    Set Variable    monitorings.services.platform.opendatahub.io default-monitoring
    ${fields} =    Set Variable    {.metadata.generation}|{${condition}.observedGeneration}|{${condition}.status}
    ${rc}    ${out} =    Run And Return Rc And Output
    ...    oc get ${monitoring_cr} -o jsonpath='${fields}'
    Should Be Equal As Integers    ${rc}    0    msg=${out}
    ${generation}    ${observed}    ${state} =    Split String    ${out}    separator=|    max_split=2
    RETURN    ${generation}    ${observed}    ${state}

Monitoring CR Reflects DSCI Config
    [Documentation]    Returns True if the Monitoring CR spec contains the managementState, metrics, traces and
    ...    alerting configuration requested in the DSCI spec.monitoring. Defaults added by the operator are ignored.
    ${rc}    ${dsci} =    Run And Return Rc And Output
    ...    oc get DSCInitialization default-dsci -o jsonpath='{.spec.monitoring}'
    Should Be Equal As Integers    ${rc}    0    msg=${dsci}
    ${monitoring_cr} =    Set Variable    monitorings.services.platform.opendatahub.io default-monitoring
    ${rc}    ${monitoring} =    Run And Return Rc And Output
    ...    oc get ${monitoring_cr} -o jsonpath='{.spec}'
    Should Be Equal As Integers    ${rc}    0    msg=${monitoring}
    # Recursive subset check: every non-empty value requested in the DSCI must appear in the Monitoring CR spec
    ${expression} =    Catenate    SEPARATOR=${SPACE}
    ...    (lambda sub, want, have: sub(sub, want, have))(
    ...    lambda sub, want, have: all(v == {} or (k in have and sub(sub, v, have[k]))
    ...    for k, v in want.items()) if isinstance(want, dict) else want == have,
    ...    {k: v for k, v in json.loads($dsci).items()
    ...    if k in ("managementState", "metrics", "traces", "alerting")},
    ...    json.loads($monitoring))
    ${reflected} =    Evaluate    ${expression}    modules=json
    RETURN    ${reflected}

Wait For CertManager Deployments To Be Available
    [Documentation]    Waits until the CertManager CR reports the controller, cainjector and webhook
    ...    deployments as Available (status True).
    [Arguments]    ${timeout}=10 min
    FOR    ${operand}    IN    controller    cainjector    webhook
        Wait Until Keyword Succeeds    ${timeout}    10 sec
        ...    Check CertManager Condition Is True    cert-manager-${operand}-deploymentAvailable
    END

Check CertManager Condition Is True
    [Documentation]    Fails unless the given condition type on the CertManager CR "cluster" has status True.
    [Arguments]    ${condition_type}
    ${rc}    ${out} =    Run And Return Rc And Output
    ...    oc get certmanager cluster -o jsonpath='{.status.conditions[?(@.type=="${condition_type}")].status}'
    Should Be Equal As Integers    ${rc}    0    msg=${out}
    Should Be Equal    ${out}    True    msg=CertManager condition ${condition_type} is '${out}'

Restart OpenTelemetry Webhook Pods
    [Documentation]    Deletes the OpenTelemetry operator webhook pods so they get recreated, and waits
    ...    for the recreated pods to be ready before returning.
    [Arguments]    ${timeout}=600s
    ${selector} =    Set Variable    app.kubernetes.io/name=opentelemetry-operator,app.kubernetes.io/component=webhook
    ${rc}    ${out} =    Run And Return Rc And Output
    ...    oc delete pod -n ${TELEMETRY_NS} -l ${selector}
    Should Be Equal As Integers    ${rc}    0    msg=${out}
    Log To Console    ${out}
    Wait For Pods To Be Ready    label_selector=${selector}    namespace=${TELEMETRY_NS}    timeout=${timeout}

Patch GatewayConfig With OIDC Info
    [Documentation]  Patches the GatewayConfig with values necessary for external OIDC
    Log  Patching gatewayconfig for OIDC  console=yes
    ${file_path} =    Set Variable    tasks/Resources/Files/
    ${gw_config_file} =  Set Variable  ${file_path}/gatewayconfig-patch-payload-apply.json
    Copy File    source=${file_path}gatewayconfig-patch-payload.json    destination=${gw_config_file}
    ${odh_client_id} =    Get Variable Value    ${CLIENT_ID_ODH_CLIENT}    odh-client
    Run    sed -i'' -e 's|<issuerURL>|${CLUSTER_OIDC_ISSUER}|' -e 's|<clientID>|${odh_client_id}|' ${gw_config_file}
    ${rc}   ${output}=    Run And Return Rc And Output
    ...         oc patch gatewayconfig/default-gateway --patch-file="${gw_config_file}" --type merge    #robocop:disable
    Should Be Equal    "${rc}"    "0"   msg=${output}

Configure OIDC Auth CR Groups
    [Documentation]  Configures RHOAI Auth CR with the OIDC admin/user groups
    ${admin_group} =    Get Variable Value    ${OIDC_ADMIN_GROUP}    ${EMPTY}
    ${user_group} =     Get Variable Value    ${OIDC_USER_GROUP}     ${EMPTY}
    IF  "${admin_group}" != ""
        Log  Patching Auth CR with adminGroups=${admin_group}, allowedGroups=${user_group}  console=yes
        ${rc}  ${output} =    Run And Return Rc And Output
        ...    oc patch Auth auth --type=merge -p '{"spec": {"adminGroups": ["${admin_group}"], "allowedGroups": ["${user_group}"]}}'    #robocop:disable
        Should Be Equal    "${rc}"    "0"   msg=${output}
    ELSE
        Log  No OIDC_ADMIN_GROUP configured, skipping Auth CR group configuration  console=yes
    END

Configure OIDC Dashboard Groups
    [Documentation]  Configures OdhDashboardConfig with the OIDC admin and user groups (must run after dashboard is ready)
    ${admin_group} =    Get Variable Value    ${OIDC_ADMIN_GROUP}    ${EMPTY}
    ${user_group} =     Get Variable Value    ${OIDC_USER_GROUP}     system:authenticated
    IF  "${admin_group}" != ""
        Log  Patching OdhDashboardConfig with adminGroups=${admin_group}, allowedGroups=${user_group}  console=yes
        Wait Until Keyword Succeeds    2 min    10 sec
        ...    Patch OdhDashboardConfig Groups    ${admin_group}    ${user_group}
    END

Patch OdhDashboardConfig Groups
    [Documentation]  Patches OdhDashboardConfig groups config (helper for retry)
    [Arguments]    ${admin_group}    ${allowed_group}
    ${rc}  ${output} =    Run And Return Rc And Output
    ...    oc patch OdhDashboardConfig odh-dashboard-config -n ${APPLICATIONS_NAMESPACE} --type merge -p '{"spec":{"groupsConfig":{"adminGroups":"${admin_group}","allowedGroups":"${allowed_group}"}}}'    #robocop:disable
    Should Be Equal    "${rc}"    "0"   msg=${output}

Wait For DSCInitialization CustomResource To Be Ready
    [Documentation]   Wait ${timeout} seconds for DSCInitialization CustomResource To Be Ready
    [Arguments]     ${timeout}=600
    Log To Console    Waiting ${timeout} seconds for DSCInitialization CustomResource To Be Ready
    ${result} =    Run Process    oc wait DSCInitialization --timeout\=${timeout}s --for jsonpath\='{.status.phase}'\=Ready --all
    ...    shell=true    stderr=STDOUT
    IF    ${result.rc} != 0
        FAIL    ${result.stdout}
    END
    ${_}  ${dsci} =    Run And Return Rc And Output    oc get DSCInitialization -o yaml
    Log To Console    DSCInitialization CustomResource Is Ready
    Log To COnsole    ${dsci}

Wait For MaaS Portal To Be Available
    [Documentation]   Wait for the Dashboard resource default-dashboard to exist, then wait ${timeout} seconds
    ...               for its MaaSPortalAvailable condition to be True
    [Arguments]     ${timeout}=600
    Wait Until Keyword Succeeds    6 min    0 sec
    ...    Is Resource Present    dashboards.components.platform.opendatahub.io    default-dashboard
    ...    ${OPERATOR_NAMESPACE}      ${IS_PRESENT}
    Log To Console    Waiting ${timeout} seconds for the MaaS Portal To Be Available
    ${result} =    Run Process    oc wait dashboards.components.platform.opendatahub.io/default-dashboard --timeout\=${timeout}s --for condition\=MaaSPortalAvailable\=True    #robocop:disable
    ...    shell=true    stderr=STDOUT
    IF    ${result.rc} != ${0}
        ${_}  ${dashboard} =    Run And Return Rc And Output    oc get dashboards.components.platform.opendatahub.io/default-dashboard -o yaml    #robocop:disable
        Log To Console    ${dashboard}
        FAIL    ${result.stdout}
    END
    Log To Console    MaaS Portal Is Available

Apply DataScienceCluster CustomResource
    [Documentation]
    [Arguments]        ${dsc_name}=${DSC_NAME}    ${dsc_template}=${DSC_TEMPLATE}
    ${file_path} =    Set Variable    tasks/Resources/Files/
    Log to Console    Requested Configuration:
    FOR    ${cmp}    IN    @{COMPONENT_LIST}
        TRY
            Log To Console    ${cmp} - ${COMPONENTS.${cmp}}
        EXCEPT
            Log To Console    ${cmp} - Removed
        END
    END
    Log to Console    message=Creating DataScience Cluster using yml template
    Create DataScienceCluster CustomResource Using Test Variables    dsc_name=${dsc_name}    dsc_template=${dsc_template}
    ${yml} =    Get File    ${file_path}dsc_apply.yml
    Log To Console    Applying DSC yaml
    Log To Console    ${yml}
    ${return_code}    ${output} =    Run And Return Rc And Output    oc apply -f ${file_path}dsc_apply.yml
    Log To Console    ${output}
    Should Be Equal As Integers  ${return_code}  0  msg=Error detected while applying DSC CR
    Remove File    ${file_path}dsc_apply.yml
    FOR    ${cmp}    IN    @{COMPONENT_LIST}
        ${cmp_dsc} =    Convert Component Into Component DSC Name     ${cmp}
        IF    $cmp not in $COMPONENTS
            ${is_nested}=    Component Is A Nested Component      ${cmp}
            IF     ${is_nested}
                Nested Component Should Not Be Enabled     ${NESTED_COMPONENT_TO_PARENT_COMPONENT.${cmp}}      ${cmp_dsc}
            ELSE
                Component Should Not Be Enabled    ${cmp_dsc}
            END
        ELSE IF    '${COMPONENTS.${cmp}}' == 'Managed'
            ${is_nested}=    Component Is A Nested Component      ${cmp}
            IF     ${is_nested}
                Nested Component Should Be Enabled     ${NESTED_COMPONENT_TO_PARENT_COMPONENT.${cmp}}      ${cmp_dsc}
            ELSE
                Component Should Be Enabled    ${cmp_dsc}
            END
        ELSE IF    '${COMPONENTS.${cmp}}' == 'Unmanaged'
            ${is_nested}=    Component Is A Nested Component      ${cmp}
            IF     ${is_nested}
                Nested Component Should Be Enabled     ${NESTED_COMPONENT_TO_PARENT_COMPONENT.${cmp}}      ${cmp_dsc}
            ELSE
                Component Should Be Enabled    ${cmp_dsc}
            END
        ELSE IF    '${COMPONENTS.${cmp}}' == 'Removed'
            ${is_nested}=    Component Is A Nested Component      ${cmp}
            IF     ${is_nested}
                Nested Component Should Not Be Enabled     ${NESTED_COMPONENT_TO_PARENT_COMPONENT.${cmp}}      ${cmp_dsc}
            ELSE
                Component Should Not Be Enabled    ${cmp_dsc}
            END
        END
    END

Create DataScienceCluster CustomResource Using Test Variables
    [Documentation]
    [Arguments]    ${dsc_name}=${DSC_NAME}    ${dsc_template}=${DSC_TEMPLATE}
    ${file_path} =    Set Variable    tasks/Resources/Files/
    ${template_to_apply} =    Set Variable    ${dsc_template}
    Log To Console    Applying DataScienceCluster from ${template_to_apply}
    Copy File    source=${file_path}${template_to_apply}    destination=${file_path}dsc_apply.yml
    Run    sed -i'' -e 's/<dsc_name>/${dsc_name}/' ${file_path}dsc_apply.yml
    # Detect whether this cluster uses the 3.5+ MaaS DSC field (aigateway.modelsAsAService)
    # or the legacy 3.4 field (kserve.modelsAsService). Check the installed CRD schema
    # directly — this works for both ODH and RHOAI and is version-string-independent.
    # In 3.5+, MaaS moved from kserve.modelsAsService → aigateway.modelsAsAService (operator #3723).
    # On 3.4.x clusters, aigateway.* fields are unknown and silently dropped by the API server.
    # Use the storage version to avoid hardcoding version index.
    # Empty output on non-zero rc → legacy path; non-zero exit treated as unknown (safe default).
    ${_crd_jsonpath} =    Catenate    SEPARATOR=
    ...    {.spec.versions[?(@.storage==true)].schema.openAPIV3Schema
    ...    .properties.spec.properties.components
    ...    .properties.aigateway.properties.modelsAsAService}
    ${_crd_rc}    ${_aigateway_in_schema} =    Run And Return Rc And Output
    ...    oc get crd datascienceclusters.datasciencecluster.opendatahub.io -o jsonpath='${_crd_jsonpath}' 2>/dev/null    #robocop:disable
    ${_is_pre_35} =    Evaluate    ${_crd_rc} == 0 and '${_aigateway_in_schema}' == ''
    ${_aigateway_present} =    Evaluate    not ${_is_pre_35}
    Log To Console    DSC CRD rc=${_crd_rc} aigateway.modelsAsAService present: ${_aigateway_present}
    ${maas_configured} =    Run Keyword And Return Status
    ...    Dictionary Should Contain Key    ${COMPONENTS}    modelsasservice
    IF    ${maas_configured} and '${COMPONENTS.modelsasservice}' == 'Managed'
        IF    ${_is_pre_35}
            # 3.4.x: populate kserve.modelsAsService (legacy field); aigateway section not understood.
            Run    sed -i'' -e 's/<modelsasservice_legacy_value>/Managed/' ${file_path}dsc_apply.yml
            Log To Console    3.4 cluster: using kserve.modelsAsService=Managed for MaaS
        ELSE
            # 3.5+: modelsAsAService requires parent aigateway Managed (operator #3723).
            # Force aigateway=Managed when callers only set modelsasservice=Managed.
            ${aigateway_present} =    Run Keyword And Return Status
            ...    Dictionary Should Contain Key    ${COMPONENTS}    aigateway
            ${aigateway_already_managed} =    Set Variable    ${FALSE}
            IF    ${aigateway_present}
                ${aigateway_already_managed} =    Evaluate    '${COMPONENTS.aigateway}' == 'Managed'
            END
            IF    not ${aigateway_already_managed}
                Set To Dictionary    ${COMPONENTS}    aigateway=Managed
                # Keep COMPONENTS visible to Apply DataScienceCluster verification/logging
                Set Global Variable    ${COMPONENTS}    # robocop: disable:replace-set-variable-with-var
                Log To Console    modelsasservice=Managed requires aigateway=Managed; updated COMPONENTS
            END
        END
    END
    # Fill legacy placeholder with Removed when not on 3.4 or MaaS not Managed
    Run    sed -i'' -e 's/<modelsasservice_legacy_value>/Removed/' ${file_path}dsc_apply.yml
    @{components_to_fill} =    Copy List    ${COMPONENT_LIST}
    FOR    ${cmp}    IN    @{components_to_fill}
            # Optional nested field. Apply Workbenches V2 To DSC Yaml writes it only when set.
            IF    '${cmp}' == 'workbenchesv2'    CONTINUE
            # Optional nested field. Apply MaaS Portal To DSC Yaml writes it only when set.
            IF    '${cmp}' == 'maasportal'    CONTINUE
            IF    $cmp not in $COMPONENTS
                Run    sed -i'' -e 's/<${cmp}_value>/Removed/' ${file_path}dsc_apply.yml
            ELSE IF    '${COMPONENTS.${cmp}}' == 'Managed'
                Run    sed -i'' -e 's/<${cmp}_value>/Managed/' ${file_path}dsc_apply.yml
            ELSE IF    '${COMPONENTS.${cmp}}' == 'Unmanaged'
                Run    sed -i'' -e 's/<${cmp}_value>/Unmanaged/' ${file_path}dsc_apply.yml
            ELSE IF    '${COMPONENTS.${cmp}}' == 'Removed'
                Run    sed -i'' -e 's/<${cmp}_value>/Removed/' ${file_path}dsc_apply.yml
            END
            # The model registry component needs to set the namespace used, so adding this special statement just for it
            IF    '${cmp}' == 'modelregistry'
                Run    sed -i'' -e 's/<modelregistry_namespace>/${MODEL_REGISTRY_NAMESPACE}/' ${file_path}dsc_apply.yml
            END
            # The workbenches component needs to set the namespace used, so adding this special statement just for it
            IF    '${cmp}' == 'workbenches'
                Run    sed -i'' -e 's/<workbenches_namespace>/${NOTEBOOKS_NAMESPACE}/' ${file_path}dsc_apply.yml
            END
    END
    Apply Workbenches V2 To DSC Yaml    ${file_path}dsc_apply.yml
    Apply MaaS Portal To DSC Yaml    ${file_path}dsc_apply.yml
    Add Model Cache Config To DSC Yaml    ${file_path}dsc_apply.yml

Apply Workbenches V2 To DSC Yaml
    [Documentation]    Sets workbenches.workbenchesV2.managementState from COMPONENTS.workbenchesv2.
    ...                Accepted values are Managed and Removed. When that key is absent, the block
    ...                stays out of the DSC and the operator default (Removed) applies.
    [Arguments]    ${dsc_yaml_path}
    ${configured} =    Evaluate    "workbenchesv2" in $COMPONENTS
    IF    not ${configured}    RETURN
    ${state} =    Set Variable    ${COMPONENTS.workbenchesv2}
    ${v2_ok} =    Evaluate    "${state}" in ("Managed", "Removed")
    IF    not ${v2_ok}
        Fail    workbenches.workbenchesV2.managementState must be Managed or Removed, got: ${state}
    END
    ${supported} =    DSC CRD Supports Workbenches V2
    IF    not ${supported}
        Fail    COMPONENTS.workbenchesv2=${state} but this DSC CRD has no workbenches.workbenchesV2 field
    END
    Log To Console    Setting workbenches.workbenchesV2.managementState=${state}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    yq -i '.spec.components.workbenches.workbenchesV2.managementState = "${state}"' ${dsc_yaml_path}
    Should Be Equal As Integers    ${rc}    0    msg=Failed to set workbenchesV2 managementState: ${output}

DSC CRD Supports Workbenches V2
    [Documentation]    Returns True when the served DataScienceCluster CRD exposes
    ...                spec.components.workbenches.workbenchesV2.managementState.
    ${rc}    ${_} =    Run And Return Rc And Output
    ...    oc explain datasciencecluster.spec.components.workbenches.workbenchesV2.managementState
    ${supported} =    Evaluate    ${rc} == 0
    RETURN    ${supported}

Apply MaaS Portal To DSC Yaml
    [Documentation]    Sets dashboard.maasPortal.managementState from COMPONENTS.maasportal.
    ...                Accepted values are Managed and Removed. When that key is absent, the block
    ...                stays out of the DSC and the operator default (Removed) applies.
    [Arguments]    ${dsc_yaml_path}
    ${configured} =    Evaluate    "maasportal" in $COMPONENTS
    IF    not ${configured}    RETURN
    ${state} =    Set Variable    ${COMPONENTS.maasportal}
    ${portal_ok} =    Evaluate    "${state}" in ("Managed", "Removed")
    IF    not ${portal_ok}
        Fail    dashboard.maasPortal.managementState must be Managed or Removed, got: ${state}
    END
    ${supported} =    DSC CRD Supports MaaS Portal
    IF    not ${supported}
        Fail    COMPONENTS.maasportal=${state} but this DSC CRD has no dashboard.maasPortal field
    END
    Log To Console    Setting dashboard.maasPortal.managementState=${state}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    yq -i '.spec.components.dashboard.maasPortal.managementState = "${state}"' ${dsc_yaml_path}
    Should Be Equal As Integers    ${rc}    0    msg=Failed to set maasPortal managementState: ${output}

DSC CRD Supports MaaS Portal
    [Documentation]    Returns True when the served DataScienceCluster CRD exposes
    ...                spec.components.dashboard.maasPortal.managementState.
    ${rc}    ${_} =    Run And Return Rc And Output
    ...    oc explain datasciencecluster.spec.components.dashboard.maasPortal.managementState
    ${supported} =    Evaluate    ${rc} == 0
    RETURN    ${supported}

Wait For DataScienceCluster CustomResource To Be Ready
  [Documentation]   Wait for DataScienceCluster CustomResource To Be Ready
  [Arguments]     ${timeout}
  Log To Console    Waiting for DataScienceCluster CustomResource To Be Ready
  ${status} =   Set Variable   False
  FOR    ${counter}    IN RANGE   ${timeout}
         ${return_code}    ${output} =    Run And Return Rc And Output   oc get DataScienceCluster --no-headers -o custom-columns=":status.phase"        #robocop:disable
         IF    '${output}' == 'Ready'
               ${status} =  Set Variable  True
               Log To Console  DataScienceCluster CustomResource is Ready
               BREAK
         END
         Sleep    1 sec
  END
  IF    '${status}' == 'False'
        Run Keyword And Continue On Failure    FAIL    Timeout- DataScienceCluster CustomResource is not Ready
  END

Convert Component Into Component DSC Name
    [Arguments]    ${component}
    ${has_diff_name}=    Run Keyword And Return Status
    ...    Dictionary Should Contain Key    ${COMPONENT_TO_COMPONENT_NAME_IN_DSC}    ${component}
    IF    ${has_diff_name}
        RETURN      ${COMPONENT_TO_COMPONENT_NAME_IN_DSC.${component}}
    ELSE
        RETURN      ${component}
    END


Component Is A Nested Component
    [Arguments]    ${component}
    ${is_nested}=    Run Keyword And Return Status
    ...    Dictionary Should Contain Key    ${NESTED_COMPONENT_TO_PARENT_COMPONENT}    ${component}
    RETURN    ${is_nested}

Component Should Be Enabled
    [Arguments]    ${component}    ${dsc_name}=${DSC_NAME}
    ${status} =   Set Variable   False
    WHILE   '${status}' != 'true'    limit=60 seconds
        ${status} =    Is Component Enabled    ${component}    ${dsc_name}
        IF    '${status}' == 'true'    BREAK
    END

Nested Component Should Be Enabled
    [Arguments]    ${parent_component}    ${nested_component}     ${dsc_name}=${DSC_NAME}
    ${status} =   Set Variable   False
    WHILE   '${status}' != 'true'    limit=60 seconds
        ${status} =    Is Nested Component Enabled    ${parent_component}    ${nested_component}    ${dsc_name}
        IF    '${status}' == 'true'    BREAK
    END

Component Should Not Be Enabled
    [Arguments]    ${component}    ${dsc_name}=${DSC_NAME}
    ${status} =   Set Variable   True
    WHILE   '${status}' != 'false'    limit=60 seconds
        ${status} =    Is Component Enabled    ${component}    ${dsc_name}
        IF    '${status}' == 'false'    BREAK
    END

Nested Component Should Not Be Enabled
    [Arguments]    ${parent_component}    ${nested_component}     ${dsc_name}=${DSC_NAME}
    ${status} =   Set Variable   True
    WHILE   '${status}' != 'false'    limit=60 seconds
        ${status} =    Is Nested Component Enabled    ${parent_component}    ${nested_component}    ${dsc_name}
        IF    '${status}' == 'false'    BREAK
    END

Get DSC Component Path
    [Documentation]    Maps a suite component name to its v3 .spec.components jq/jsonpath (leading dot).
    ...                The v3 DSC reorg renamed modelregistry->aiHub, feastoperator->data.featureStore,
    ...                dataregistry->data.dataRegistry, dataconnecthub->data.dataConnectHub,
    ...                and dashboard->dashboard.standard. workbenchesv2 is workbenches.workbenchesV2,
    ...                and maasportal is dashboard.maasPortal.
    [Arguments]    ${component}
    IF    "${component}" == "modelregistry"
        RETURN    .spec.components.aiHub.managementState
    ELSE IF    "${component}" == "feastoperator"
        RETURN    .spec.components.data.featureStore.managementState
    ELSE IF    "${component}" == "dataregistry"
        RETURN    .spec.components.data.dataRegistry.managementState
    ELSE IF    "${component}" == "dataconnecthub"
        RETURN    .spec.components.data.dataConnectHub.managementState
    ELSE IF    "${component}" == "dashboard"
        RETURN    .spec.components.dashboard.standard.managementState
    ELSE IF    "${component}" == "workbenchesv2"
        RETURN    .spec.components.workbenches.workbenchesV2.managementState
    ELSE IF    "${component}" == "maasportal"
        RETURN    .spec.components.dashboard.maasPortal.managementState
    END
    RETURN    .spec.components.${component}.managementState

Get DSC Component Patch
    [Documentation]    Builds a v3 merge patch to set or remove a component's managementState.
    ...                An empty state removes the field when restoring the original DSC configuration.
    ...                Mirrors Get DSC Component Path: the v3 DSC reorg renamed
    ...                modelregistry->aiHub, feastoperator->data.featureStore,
    ...                dataregistry->data.dataRegistry, dataconnecthub->data.dataConnectHub,
    ...                and dashboard->dashboard.standard. workbenchesv2 is workbenches.workbenchesV2,
    ...                and maasportal is dashboard.maasPortal. An empty state clears either field.
    ...                All other components keep their flat name.
    ...                A flat .spec.components.${component}.managementState patch is silently
    ...                dropped for these renamed components on a v3-served DSC (RHOAIENG-101062).
    [Arguments]    ${component}    ${state}
    IF    "${component}" == "modelregistry"
        RETURN    {"spec":{"components":{"aiHub":{"managementState":"${state}"}}}}
    ELSE IF    "${component}" == "feastoperator"
        IF    "${state}" == "${EMPTY}"
            RETURN    {"spec":{"components":{"data":{"featureStore":{"managementState":null}}}}}
        END
        RETURN    {"spec":{"components":{"data":{"featureStore":{"managementState":"${state}"}}}}}
    ELSE IF    "${component}" == "dataregistry"
        IF    "${state}" == "${EMPTY}"
            RETURN    {"spec":{"components":{"data":{"dataRegistry":{"managementState":null}}}}}
        END
        RETURN    {"spec":{"components":{"data":{"dataRegistry":{"managementState":"${state}"}}}}}
    ELSE IF    "${component}" == "dataconnecthub"
        IF    "${state}" == "${EMPTY}"
            RETURN    {"spec":{"components":{"data":{"dataConnectHub":{"managementState":null}}}}}
        END
        RETURN    {"spec":{"components":{"data":{"dataConnectHub":{"managementState":"${state}"}}}}}
    ELSE IF    "${component}" == "dashboard"
        RETURN    {"spec":{"components":{"dashboard":{"standard":{"managementState":"${state}"}}}}}
    ELSE IF    "${component}" == "workbenchesv2"
        IF    "${state}" == "${EMPTY}"
            RETURN
            ...    {"spec":{"components":{"workbenches":{"workbenchesV2":{"managementState":null}}}}}
        END
        RETURN
        ...    {"spec":{"components":{"workbenches":{"workbenchesV2":{"managementState":"${state}"}}}}}
    ELSE IF    "${component}" == "maasportal"
        IF    "${state}" == "${EMPTY}"
            RETURN
            ...    {"spec":{"components":{"dashboard":{"maasPortal":{"managementState":null}}}}}
        END
        RETURN
        ...    {"spec":{"components":{"dashboard":{"maasPortal":{"managementState":"${state}"}}}}}
    END
    RETURN    {"spec":{"components":{"${component}":{"managementState":"${state}"}}}}

Is Component Enabled
    [Documentation]    Returns the enabled status of a single component (true/false).
    ...                Reads the DSC using the served CRD version. v3 maps modelregistry, feastoperator,
    ...                dataregistry, dataconnecthub, and dashboard onto their reorganized paths.
    ...                v2 reads flat component names.
    [Arguments]    ${component}    ${dsc_name}=${DSC_NAME}
    ${jq_path} =    Get DSC Component Path    ${component}
    ${return_code}    ${output} =    Run And Return Rc And Output    oc get datasciencecluster ${dsc_name} -o json | jq '${jq_path} // "Removed"'  #robocop:disable
    Log    ${output}
    Should Be Equal As Integers  ${return_code}  0  msg=Error detected while getting component status
    ${n_output} =    Evaluate    '${output}' == ''
    IF  ${n_output}
          RETURN    false
    ELSE IF    ${output} == "Removed"
          RETURN    false
    ELSE IF    ${output} == "Managed"
          RETURN    true
    ELSE IF    ${output} == "Unmanaged"
          RETURN    true
    END

Is Nested Component Enabled
    [Documentation]    Returns the enabled status of a nested component (true/false).
    ...                Nested MaaS components live under aigateway (modelsAsAService, batchGateway)
    ...                on both the v2 and v3 DataScienceCluster schemas. Also used for
    ...                workbenches (workbenchesV2) and dashboard (maasPortal).
    [Arguments]    ${parent_component}    ${nested_component}    ${dsc_name}=${DSC_NAME}
    ${return_code}    ${output} =    Run And Return Rc And Output    oc get datasciencecluster ${dsc_name} -o json | jq '.spec.components.${parent_component}.${nested_component}.managementState // "Removed"'  #robocop:disable
    Log    ${output}
    Should Be Equal As Integers  ${return_code}  0  msg=Error detected while getting nested component status
    ${n_output} =    Evaluate    '${output}' == ''
    IF  ${n_output}
          RETURN    false
    ELSE IF    ${output} == "Removed"
          RETURN    false
    ELSE IF    ${output} == "Managed"
          RETURN    true
    ELSE IF    ${output} == "Unmanaged"
          RETURN    true
    END

Wait for Catalog To Be Ready
    [Documentation]    Verify catalog is Ready OR NOT
    [Arguments]    ${namespace}=openshift-marketplace   ${catalog_name}=odh-catalog-dev   ${timeout}=30
    Log    Waiting for the '${catalog_name}' CatalogSource in '${namespace}' namespace to be in 'Ready' status state
    ...    console=yes
    Wait Until Keyword Succeeds    12 times   10 seconds
    ...   Catalog Is Ready    ${namespace}   ${catalog_name}
    Log    CatalogSource '${catalog_name}' in '${namespace}' namespace in 'Ready' status now, let's continue
    ...    console=yes

Catalog Is Ready
    [Documentation]   Check whether given CatalogSource is Ready
    [Arguments]    ${namespace}=openshift-marketplace   ${catalog_name}=odh-catalog-dev
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc get catalogsources ${catalog_name} -n ${namespace} -o json | jq ."status.connectionState.lastObservedState"    # robocop: disable:line-too-long
    Should Be Equal As Integers   ${rc}  0  msg=Error detected while getting CatalogSource status state
    Should Be Equal As Strings    "READY"    ${output}

Install Cert Manager Operator Via Cli
    [Documentation]    Install Cert Manager Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${CERT_MANAGER_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=Cert Manager Operator is already installed
    ELSE
        ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${CERT_MANAGER_NS}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${CERT_MANAGER_OP_NAME}
             ...    namespace=${CERT_MANAGER_NS}
             ...    subscription_name=${CERT_MANAGER_SUB_NAME}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${CERT_MANAGER_OP_NAME}
             ...    operator_group_ns=${CERT_MANAGER_NS}
             ...    operator_group_target_ns=${NONE}
             ...    channel=${CERT_MANAGER_CHANNEL_NAME}
        Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${CERT_MANAGER_SUB_NAME}
             ...    namespace=${CERT_MANAGER_NS}
             ...    retry=150
        Wait For Pods To Be Ready    label_selector=name=cert-manager-operator
             ...    namespace=${CERT_MANAGER_NS}
    END

Install Leader Worker Set Operator Via Cli
    [Documentation]    Install Leader Worker Set Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${LWS_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=Leader Worker Set Operator is already installed
    ELSE
        ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${LWS_OP_NS}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${LWS_OP_NAME}
             ...    namespace=${LWS_OP_NS}
             ...    subscription_name=${LWS_SUB_NAME}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${LWS_OP_NAME}
             ...    operator_group_ns=${LWS_OP_NS}
             ...    operator_group_target_ns=${LWS_OP_NS}
             ...    channel=${LWS_CHANNEL_NAME}
        Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${LWS_SUB_NAME}
             ...    namespace=${LWS_OP_NS}
             ...    retry=150
        Wait For Pods To Be Ready    label_selector=name=openshift-lws-operator
             ...    namespace=${LWS_OP_NS}
        Configure Leader Worker Set Operator
    END

Configure Leader Worker Set Operator
    [Documentation]    Configure LeaderWorkerSetOperator custom resource after operator installation
    Log To Console    Configuring LeaderWorkerSetOperator resource
    ${rc}    ${output} =    Run And Return Rc And Output    sh tasks/Resources/RHODS_OLM/install/configure_lws_operator.sh
    Log    ${output}    console=yes
    Run Keyword And Continue On Failure    Should Be Equal As Numbers    ${rc}    ${0}
    IF    ${rc} != ${0}
        Log    Unable to configure LeaderWorkerSetOperator resource.\nCheck the cluster please    console=yes
        ...    level=ERROR
    END

Install Connectivity Link Operator Via Cli
    [Documentation]    Install Red Hat Connectivity Link Operator Via CLI
    ...                Installing in ${CONNECTIVITY_LINK_NS} namespace with operator group
    ...                ensures all resources are created in ${CONNECTIVITY_LINK_NS}.
    ${arch_type} =    Get Node Architecture
    IF    '${arch_type}' == 's390x' or '${arch_type}' == 'ppc64le'
        Log    Skipping Red Hat Connectivity Link Operator installation for s390x/ppc64le architecture    console=yes
        Log    Skipping Authorino Operator installation for s390x/ppc64le architecture    console=yes
        RETURN
    END
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${CONNECTIVITY_LINK_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=Red Hat Connectivity Link Operator is already installed
    ELSE
        Configure Gateway API
        ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${CONNECTIVITY_LINK_NS} --dry-run=client -o yaml | oc apply -f -
        Should Be Equal As Integers    ${rc}    ${0}    msg=Failed to create namespace ${CONNECTIVITY_LINK_NS}: ${out}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${CONNECTIVITY_LINK_OP_NAME}
             ...    namespace=${CONNECTIVITY_LINK_NS}
             ...    subscription_name=${CONNECTIVITY_LINK_SUB_NAME}
             ...    catalog_source_name=redhat-operators
             ...    channel=${CONNECTIVITY_LINK_CHANNEL_NAME}
             ...    operator_group_name=${CONNECTIVITY_LINK_OP_NAME}
             ...    operator_group_ns=${CONNECTIVITY_LINK_NS}
             ...    operator_group_target_ns=${NONE}
             ...    starting_csv=${CONNECTIVITY_LINK_STARTING_CSV}
             ...    approval=Manual
        Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${CONNECTIVITY_LINK_SUB_NAME}
             ...    namespace=${CONNECTIVITY_LINK_NS}
             ...    retry=150
        # Wait for rhcl-operator to be ready
        Wait Until Csv Is Ready    display_name=${CONNECTIVITY_LINK_OP_NAME}
             ...    operators_namespace=${CONNECTIVITY_LINK_NS}    timeout=5m
        # Skip configure_connectivity_link_operator.sh for s390x/ppc64le architecture
        ${arch_type} =    Get Node Architecture
        IF    '${arch_type}' not in ['s390x', 'ppc64le']
            ${rc}    ${output} =    Run And Return Rc And Output    sh tasks/Resources/RHODS_OLM/install/configure_connectivity_link_operator.sh
            Log    ${output}    console=yes
            IF    ${rc} != ${0}
                Log    Unable to configure Connectivity Link.\nCheck the cluster please    console=yes
                ...    level=ERROR
                FAIL    Unable to configure Connectivity Link
            END
            Configure Authorino
        ELSE
            Log    Skipping configure_connectivity_link_operator.sh for s390x/ppc64le architecture    console=yes
            Log    Skipping Authorino configuration for s390x/ppc64le architecture    console=yes
        END
    END

Configure Authorino
    [Documentation]    Configure Authorino with SSL after Kuadrant is configured.

    Log To Console    Configuring Authorino with SSL
    ${rc}    ${output} =    Run And Return Rc And Output    sh tasks/Resources/RHODS_OLM/install/configure_authorino.sh
    Log    ${output}    console=yes
    Run Keyword And Continue On Failure    Should Be Equal As Numbers    ${rc}    ${0}
    IF    ${rc} != ${0}
        Log    Unable to configure Authorino namespace.\nCheck the cluster please    console=yes
        ...    level=ERROR
        FAIL    Unable to configure Authorino
    END

    Log To Console    Updating Authorino to enable SSL...
    ${rc}    ${output} =    Run And Return Rc And Output    sh tasks/Resources/RHODS_OLM/install/update_authorino_ssl.sh
    Log    ${output}    console=yes
    Run Keyword And Continue On Failure    Should Be Equal As Numbers    ${rc}    ${0}
    IF    ${rc} != ${0}
        Log    Unable to update Authorino with SSL configuration.\nCheck the cluster please    console=yes
        ...    level=ERROR
        FAIL    Unable to update Authorino with SSL configuration
    END

    Log To Console    Waiting for Authorino deployment rollout to complete...
    ${rc}    ${out} =    Run And Return Rc And Output
    ...    oc rollout status deployment/authorino -n ${CONNECTIVITY_LINK_NS} --timeout=120s
    Log    ${out}    console=yes

    Log To Console    Waiting for Authorino to be ready with SSL...
    # workaround for https://github.com/kubernetes/kubectl/issues/1120 (old authorino pod is still terminating when we run oc wait)
    Sleep  15s
    Wait For Pods To Be Ready    label_selector=authorino-resource=authorino
    ...    namespace=${CONNECTIVITY_LINK_NS}    timeout=150s

Install Kueue Operator Via Cli
    [Documentation]    Install Kueue Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${KUEUE_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=Kueue Operator is already installed
    ELSE
        ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${KUEUE_NS}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${KUEUE_OP_NAME}
             ...    namespace=${KUEUE_NS}
             ...    subscription_name=${KUEUE_SUB_NAME}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${KUEUE_OP_NAME}
             ...    operator_group_ns=${KUEUE_NS}
             ...    operator_group_target_ns=${NONE}
             ...    channel=${KUEUE_CHANNEL_NAME}
        Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${KUEUE_SUB_NAME}
             ...    namespace=${KUEUE_NS}
             ...    retry=150
        Wait For Pods To Be Ready    label_selector=name=openshift-kueue-operator
             ...    namespace=${KUEUE_NS}
    END

Create JobSetOperator CR
    [Documentation]      Deploys JobSetOperator cluster CR for trainer component
    ${file_path} =    Set Variable    tasks/Resources/Files/
    Copy File    source=${file_path}jobsetoperator_template.yaml   destination=${file_path}jobsetoperator_apply.yml
    Run    sed -i'' -e 's/<jobsetoperator_name>/${JOBSETOPERATOR_NAME}/' ${file_path}jobsetoperator_apply.yml
    Run    sed -i'' -e 's/<jobsetoperator_namespace>/${JOBSET_NS}/' ${file_path}jobsetoperator_apply.yml
    ${return_code}    ${output} =    Run And Return Rc And Output    oc apply -f ${file_path}jobsetoperator_apply.yml
    Log To Console    ${output}
    Should Be Equal As Integers  ${return_code}  0  msg=Error detected while creating JobSetOperator CR

Install JobSet Operator Via Cli
    [Documentation]    Install JobSet Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${JOBSET_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=JobSet Operator is already installed
    ELSE
        ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${JOBSET_NS}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${JOBSET_OP_NAME}
             ...    namespace=${JOBSET_NS}
             ...    subscription_name=${JOBSET_SUB_NAME}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${JOBSET_OP_NAME}
             ...    operator_group_ns=${JOBSET_NS}
             ...    operator_group_target_ns=${JOBSET_NS}
             ...    channel=${JOBSET_CHANNEL_NAME}
        Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${JOBSET_SUB_NAME}
             ...    namespace=${JOBSET_NS}
             ...    retry=150
        Wait For Pods To Be Ready    label_selector=name=jobset-operator
             ...    namespace=${JOBSET_NS}
    END

Install Keycloak Operator Via Cli
    [Documentation]    Install the community Keycloak Operator Via CLI from community-operators into keycloak-system,
    ...                with an OperatorGroup that targets only that namespace, the way models-as-a-service
    ...                scripts/setup-keycloak.sh installs it (same Subscription, OperatorGroup, channel and namespace).
    ...                If keycloak-operator has a Subscription in any namespace, skips the install and its waits and
    ...                checks nothing. The CLI uninstall leaves the operator, its namespace and CRDs; whoever sets
    ...                INSTALL_KEYCLOAK_OPERATOR removes them by hand.
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${KEYCLOAK_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=Keycloak Operator is already installed
    ELSE
        ${rc}    ${out} =    Run And Return Rc And Output
        ...    oc create namespace ${KEYCLOAK_OP_NS} --dry-run=client -o yaml | oc apply -f -
        Should Be Equal As Integers    ${rc}    ${0}    msg=Failed to create namespace ${KEYCLOAK_OP_NS}: ${out}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${KEYCLOAK_OP_NAME}
             ...    namespace=${KEYCLOAK_OP_NS}
             ...    subscription_name=${KEYCLOAK_SUB_NAME}
             ...    catalog_source_name=${COMMUNITY_OPERATORS_CS}
             ...    operator_group_name=${KEYCLOAK_OPERATOR_GROUP_NAME}
             ...    operator_group_ns=${KEYCLOAK_OP_NS}
             ...    operator_group_target_ns=${KEYCLOAK_OP_NS}
             ...    channel=${KEYCLOAK_CHANNEL_NAME}
        Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${KEYCLOAK_SUB_NAME}
             ...    namespace=${KEYCLOAK_OP_NS}
             ...    retry=150
        Wait Until Csv Is Ready    display_name=${KEYCLOAK_OP_NAME}
             ...    operators_namespace=${KEYCLOAK_OP_NS}    timeout=5m
    END

Install Kueue Dependencies
    [Documentation]    Install Dependent Operators For Kueue
    Install Cert Manager Operator Via Cli
    Install Kueue Operator Via Cli

Install JobSet Dependencies
    Install JobSet Operator Via Cli
    Create JobSetOperator CR

Get Node Architecture
    [Documentation]    Returns the CPU architecture of the cluster worker nodes (amd64, arm64, s390x, ppc64le).
    ...                Read from the worker nodes, not from ARCH_TYPE and not from the control plane.
    ...                Fails if the worker nodes have different architectures.
    ${rc}    ${archs} =    Run And Return Rc And Output
    ...    oc get nodes -l node-role.kubernetes.io/worker= -o jsonpath='{.items[*].status.nodeInfo.architecture}'
    IF    ${rc} != 0
        Fail    msg=Failed to read worker node architecture: ${archs}
    END
    ${unique_archs} =    Evaluate    sorted(set("""${archs}""".split()))
    IF    not ${unique_archs}
        Fail    msg=No worker nodes found, unable to determine node architecture
    END
    ${arch_count} =    Get Length    ${unique_archs}
    IF    ${arch_count} > 1
        Fail    msg=Worker nodes have mixed architectures: ${unique_archs}
    END
    RETURN    ${unique_archs}[0]

Install Agent Sandbox Operator Via Cli
    [Documentation]    Install Red Hat build of Agent Sandbox Operator via CLI.
    ...                Skips non-amd64 nodes (arm64, s390x, ppc64le) because the published controller is amd64-only.
    ...                Architecture comes from the node, not ARCH_TYPE.
    ...                Skips, with a warning, when the operator is not published in OperatorHub yet.
    ${node_arch} =    Get Node Architecture
    IF    '${node_arch}' != 'amd64'
        Log    Skipping agent-sandbox-operator on ${node_arch} (controller image is amd64-only)    console=yes
        RETURN
    END
    ${is_installed} =    Check If Operator Is Installed Via CLI    ${AGENT_SANDBOX_OP_NAME}
    IF    ${is_installed}
        Log To Console    message=Agent Sandbox Operator is already installed
    ELSE
        ${is_available} =    Check If Operator Is Available In OperatorHub Via CLI
        ...    operator_name=${AGENT_SANDBOX_OP_NAME}    catalog_source_name=redhat-operators
        IF    not ${is_available}
            Log    Agent Sandbox Operator not found in OperatorHub (redhat-operators catalog), skipping it
            ...    level=WARN    console=yes
            RETURN
        END
        ${rc}    ${out} =    Run And Return Rc And Output
        ...    oc create namespace ${AGENT_SANDBOX_NS} --dry-run=client -o yaml | oc apply -f -
        Should Be Equal As Integers    ${rc}    ${0}    msg=Failed to create namespace ${AGENT_SANDBOX_NS}: ${out}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${AGENT_SANDBOX_OP_NAME}
        ...    namespace=${AGENT_SANDBOX_NS}
        ...    subscription_name=${AGENT_SANDBOX_SUB_NAME}
        ...    catalog_source_name=redhat-operators
        ...    operator_group_name=${AGENT_SANDBOX_NS}
        ...    operator_group_ns=${AGENT_SANDBOX_NS}
        ...    operator_group_target_ns=${NONE}
        ...    channel=${AGENT_SANDBOX_CHANNEL_NAME}
        ...    approval=Automatic
        Wait Until Operator Subscription Last Condition Is
        ...    type=CatalogSourcesUnhealthy    status=False
        ...    reason=AllCatalogSourcesHealthy    subscription_name=${AGENT_SANDBOX_SUB_NAME}
        ...    namespace=${AGENT_SANDBOX_NS}
        ...    retry=150
        Wait For Pods To Be Ready    label_selector=app=agent-sandbox-controller
        ...    namespace=${AGENT_SANDBOX_NS}
    END

Install Cluster Observability Operator Via Cli
    [Documentation]    Install Cluster Observability Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${CLUSTER_OBS_OP_NAME}
    IF    not ${is_installed}
          ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${CLUSTER_OBS_NS}
          Install ISV Operator From OperatorHub Via CLI    operator_name=${CLUSTER_OBS_OP_NAME}
             ...    subscription_name=${CLUSTER_OBS_SUB_NAME}
             ...    namespace=${CLUSTER_OBS_NS}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${CLUSTER_OBS_OP_NAME}
             ...    operator_group_ns=${CLUSTER_OBS_NS}
             ...    operator_group_target_ns=${NONE}
          Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${CLUSTER_OBS_SUB_NAME}
             ...    namespace=${CLUSTER_OBS_NS}
             ...    retry=150
          Wait For Pods To Be Ready    label_selector=app.kubernetes.io/part-of=observability-operator
             ...    namespace=${CLUSTER_OBS_NS}
    ELSE
          Log To Console    message=Cluster Observability Operator is already installed
    END

Install Tempo Operator Via Cli
    [Documentation]    Install Tempo Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${TEMPO_OP_NAME}
    IF    not ${is_installed}
          ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${TEMPO_NS}
          Install ISV Operator From OperatorHub Via CLI    operator_name=${TEMPO_OP_NAME}
             ...    subscription_name=${TEMPO_SUB_NAME}
             ...    namespace=${TEMPO_NS}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${TEMPO_OP_NAME}
             ...    operator_group_ns=${TEMPO_NS}
             ...    operator_group_target_ns=${NONE}
          Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${TEMPO_SUB_NAME}
             ...    namespace=${TEMPO_NS}
             ...    retry=150
          Wait For Pods To Be Ready    label_selector=app.kubernetes.io/part-of=tempo-operator
             ...    namespace=${TEMPO_NS}
    ELSE
          Log To Console    message=Tempo Operator is already installed
    END

Install OpenTelemetry Operator Via Cli
    [Documentation]    Install OpenTelemetry Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${TELEMETRY_OP_NAME}
    IF    not ${is_installed}
          ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${TELEMETRY_NS}
          Install ISV Operator From OperatorHub Via CLI    operator_name=${TELEMETRY_OP_NAME}
             ...    subscription_name=${TELEMETRY_SUB_NAME}
             ...    namespace=${TELEMETRY_NS}
             ...    catalog_source_name=redhat-operators
             ...    operator_group_name=${TELEMETRY_OP_NAME}
             ...    operator_group_ns=${TELEMETRY_NS}
             ...    operator_group_target_ns=${NONE}
          Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${TELEMETRY_SUB_NAME}
             ...    namespace=${TELEMETRY_NS}
             ...    retry=150
          Wait For Pods To Be Ready    label_selector=app.kubernetes.io/name=opentelemetry-operator
             ...    namespace=${TELEMETRY_NS}
    ELSE
          Log To Console    message=OpenTelemetry Operator is already installed
    END

Install Custom Metrics Autoscaler Operator Via Cli
    [Documentation]    Install Custom Metrics Autoscaler Operator (KEDA) Via CLI
    ${is_installed} =    Check If Operator Is Installed Via CLI    ${CMA_OP_NAME}
    IF    not ${is_installed}
        ${rc}    ${out} =    Run And Return Rc And Output    oc create namespace ${CMA_NS}
        Install ISV Operator From OperatorHub Via CLI    operator_name=${CMA_OP_NAME}
            ...    namespace=${CMA_NS}
            ...    subscription_name=${CMA_SUB_NAME}
            ...    catalog_source_name=redhat-operators
            ...    operator_group_name=${CMA_OP_NAME}
            ...    operator_group_ns=${CMA_NS}
            ...    operator_group_target_ns=${NONE}
            ...    channel=${CMA_CHANNEL_NAME}
        Wait Until Operator Subscription Last Condition Is
            ...    type=CatalogSourcesUnhealthy    status=False
            ...    reason=AllCatalogSourcesHealthy    subscription_name=${CMA_SUB_NAME}
            ...    namespace=${CMA_NS}
            ...    retry=150
        Wait For Pods To Be Ready    label_selector=name=custom-metrics-autoscaler-operator
            ...    namespace=${CMA_NS}
    ELSE
        Log To Console    message=Custom Metrics Autoscaler Operator (KEDA) is already installed
    END

Install RHOAI Dependencies With GitOps Repo
    [Documentation]    Install dependent operators required for RHOAI installation using GitOps
    [Arguments]     ${enable_new_observability_stack}
    ...    ${gitops_repo_branch}=${GITOPS_DEFAULT_REPO_BRANCH}
    ...    ${gitops_repo}=${GITOPS_DEFAULT_REPO}
    Clone OLM Install Repo
    ${m_flag} =    Set Variable If    not ${enable_new_observability_stack}    -M    ${EMPTY}
    ${r_flag} =    Set Variable If    "${gitops_repo}" != "${EMPTY}"    -r ${gitops_repo}    ${EMPTY}
    ${return_code} =    Run And Watch Command
    ...    cd ${EXECDIR}/${OLM_DIR} && ./setup-dependencies.sh -b ${gitops_repo_branch} ${m_flag} ${r_flag}
    ...    timeout=20 min
    Should Be Equal As Integers   ${return_code}   0   msg=Error detected installing RHOAI dependencies using GitOps

Install RHOAI Dependencies With CLI
    [Documentation]    Install dependent operators required for RHOAI installation using CLI
    Install Kueue Dependencies
    Install Leader Worker Set Operator Via Cli
    Install Connectivity Link Operator Via Cli
    ${node_arch} =    Get Node Architecture
    IF    '${node_arch}' not in ['arm64', 's390x', 'ppc64le']
        Install NFS Operator Via Cli
        Deploy NFS Provisioner
        Verify NFS Storage Class
    ELSE
        Log    Skipping NFS Operator installation on ${node_arch} (operator image is only available for amd64)
        ...    console=yes
    END
    Install JobSet Dependencies
    Install Agent Sandbox Operator Via Cli
    ${arch_type} =    Get Node Architecture
    IF    '${arch_type}' not in ['s390x', 'ppc64le']
        Configure MaaS Database
        Configure MaaS Gateway API
    END

Install Observability Dependencies
    [Documentation]    Install dependent operators related to Observability
    Install Cluster Observability Operator Via Cli
    Install Tempo Operator Via Cli
    Install OpenTelemetry Operator Via Cli
    Install Custom Metrics AutoScaler Operator Via Cli

Create Namespace With Label
    [Documentation]    Creates a namespace and adds a specific label to it
    [Arguments]    ${namespace}   ${label}
    ${rc}=    Run And Return Rc    oc get namespace ${namespace}
    IF  ${rc} != ${0}
         ${create_ns_rc} =    Run And Return Rc    oc create namespace ${namespace}
         IF   ${create_ns_rc} == 0
                Log To Console    Namespace ${namespace} created successfully
         ELSE
                FAIL     Can not create namespace ${namespace}
         END
    END
    ${add_label_rc} =    Run And Return Rc     oc label namespace ${namespace} ${label}
    IF   ${add_label_rc} == 0
            Log To Console    Label ${label} added to namespace ${namespace} successfully
    ELSE
            FAIL     Can not add label ${label} to namespace ${namespace}
    END

Configure Custom Operator Namespace
    [Documentation]    Configures a custom namespace to be able to be used as the ODH/RHOAI operator namespace.
    ...                If this namespace does not exist, it will be created.
    [Arguments]    ${namespace}
    Create Namespace With Label    ${namespace}    opendatahub.io/custom-namespace=true

Configure Custom Applications Namespace
    [Documentation]    Configures a custom namespace to be able to be used as the ODH/RHOAI applications namespace.
    ...                If this namespace does not exist, it will be created.
    [Arguments]    ${namespace}
    Create Namespace With Label    ${namespace}    opendatahub.io/application-namespace=true

Configure Custom Workbenches Namespace
    [Documentation]    Configures a custom namespace to be able to be used as the ODH/RHOAI workbenches namespace.
    ...                If this namespace does not exist, it will be created.
    [Arguments]    ${namespace}
    Create Namespace With Label    ${namespace}    opendatahub.io/workbenches-namespace=true

Configure Custom Model Registry Namespace
    [Documentation]    Configures a custom namespace to be able to be used as the ODH/RHOAI model registry namespace.
    ...                If this namespace does not exist, it will be created.
    [Arguments]    ${namespace}
    Create Namespace With Label    ${namespace}    opendatahub.io/model-registry-namespace=true

Configure Custom Namespaces
    [Documentation]    Configures operator, application, workbenches and model registry namespaces when they are set as custom ones
    IF   "${OPERATOR_NAMESPACE}" != "${DEFAULT_OPERATOR_NAMESPACE_RHOAI}" and "${OPERATOR_NAMESPACE}" != "${DEFAULT_OPERATOR_NAMESPACE_ODH}"
       # If the operator namespace is not the default one, we need to check if exists
       # and create if not prior to installing ODH/RHOAI. Adding a custom label for automation purposes.
       Configure Custom Operator Namespace    ${OPERATOR_NAMESPACE}
    END
    IF   "${APPLICATIONS_NAMESPACE}" != "${DEFAULT_APPLICATIONS_NAMESPACE_RHOAI}" and "${APPLICATIONS_NAMESPACE}" != "${DEFAULT_APPLICATIONS_NAMESPACE_ODH}"
       # If the applications namespace is not the default one, we need to apply some steps prior to installing ODH/RHOAI
       Configure Custom Applications Namespace    ${APPLICATIONS_NAMESPACE}
    END
    IF  "${NOTEBOOKS_NAMESPACE}" != "${DEFAULT_WORKBENCHES_NAMESPACE_RHOAI}" and "${NOTEBOOKS_NAMESPACE}" != "${DEFAULT_WORKBENCHES_NAMESPACE_ODH}"
       # If the workbenches namespace is not the default one, we need to create prior to installing ODH/RHOAI
       Configure Custom Workbenches Namespace    ${NOTEBOOKS_NAMESPACE}
    END
    IF  "${MODEL_REGISTRY_NAMESPACE}" != "${EMPTY}" and "${MODEL_REGISTRY_NAMESPACE}" != "${DEFAULT_MODEL_REGISTRY_NAMESPACE_RHOAI}" and "${MODEL_REGISTRY_NAMESPACE}" != "${DEFAULT_MODEL_REGISTRY_NAMESPACE_ODH}"
       # If the model registry namespace is not the default one, we need to create prior to installing ODH/RHOAI
       Configure Custom Model Registry Namespace    ${MODEL_REGISTRY_NAMESPACE}
    END

Create DSCI With Custom Namespaces
    [Documentation]    Recreates a DSCI pointing to a custom applications namespace
    # If the applications namespace is not the default one, we need to add a new workflow where we need to wait the
    # DSCI to be deleted and recreate it using the proper applications namespace.
    # This is needed because by default, the DSCI is automatically created pointing to the default apps namespace.
    Wait Until Keyword Succeeds    2 min    0 sec
    ...        Run And Return Rc      oc get DSCInitialization default-dsci
    ${delete_dsci_rc}    ${delete_dsci_out}    Run And Return Rc And Output    oc delete DSCInitialization --all --ignore-not-found
    IF   ${delete_dsci_rc} == 0
         Log To Console    DSCInitialization CRs successfully deleted
    ELSE
         FAIL     Cannot delete DSCInitialization CRs: ${delete_dsci_out}
    END
    ${delete_auth_rc} =    Run And Return Rc    oc delete Auth --all --ignore-not-found
    IF   ${delete_auth_rc} == 0
         Log To Console    Auth CRs successfully deleted
    ELSE
         FAIL     Cannot delete Auth CRs
    END
    Wait Until Keyword Succeeds    3 min    0 sec
    ...    Is Resource Present    DSCInitialization    ${DSCI_NAME}
    ...    ${OPERATOR_NAMESPACE}      ${IS_NOT_PRESENT}
    Wait Until Keyword Succeeds    3 min    0 sec
    ...    Is Resource Present    Auth    auth
    ...    ${OPERATOR_NAMESPACE}      ${IS_NOT_PRESENT}
    Apply DSCInitialization CustomResource    dsci_name=${DSCI_NAME}
    Wait For DSCInitialization CustomResource To Be Ready

Set Component State
    [Documentation]    Set component state in Data Science Cluster (state should be Managed or Removed).
    ...                Uses the v3-aware .spec.components path (see Get DSC Component Patch) so a flat
    ...                patch is not silently dropped for renamed components on v3 (RHOAIENG-101062).
    [Arguments]    ${component}    ${state}    ${dsc_name}=${EMPTY}
    IF    "${dsc_name}" == "${EMPTY}"
        ${result} =    Run Process    oc get datascienceclusters.datasciencecluster.opendatahub.io -o name
        ...    shell=true    stderr=STDOUT
    ELSE
        ${result} =    Run Process    oc get datascienceclusters.datasciencecluster.opendatahub.io ${dsc_name} -o name
        ...    shell=true    stderr=STDOUT
    END
    IF    $result.stdout == ""
        FAIL    Can not find datasciencecluster
    END
    ${cluster_name} =    Set Variable    ${result.stdout}
    ${patch} =    Get DSC Component Patch    ${component}    ${state}
    ${result} =    Run Process    oc patch ${cluster_name} --type merge -p '${patch}'
    ...    shell=true    stderr=STDOUT
    IF    $result.rc != 0
        FAIL    Can not enable ${component}: ${result.stdout}
    END
    Log To Console    Component ${component} state was set to ${state}

Patch V2 DSC Component And Expect Rejection
    [Documentation]    PATCH a retired v2-only DSC component; expect apiserver/webhook denial (403 body).
    ...                Use when storage is v3 and unversioned oc patch drops unknown fields.
    [Arguments]    ${dsc_name}    ${component}    ${state}    ${expected_fragment}
    ${rc}    ${api_server} =    Run And Return Rc And Output    oc whoami --show-server
    Should Be Equal As Integers    ${rc}    0    msg=Cannot read API server: ${api_server}
    ${rc}    ${token} =    Run And Return Rc And Output    oc whoami -t
    Should Be Equal As Integers    ${rc}    0    msg=Cannot read OpenShift token
    ${patch} =    Set Variable    {"spec":{"components":{"${component}":{"managementState":"${state}"}}}}
    ${url} =    Set Variable    ${api_server}/apis/datasciencecluster.opendatahub.io/v2/datascienceclusters/${dsc_name}
    ${result} =    Run Process    curl    -sk    -X    PATCH
    ...    -H    Authorization: Bearer ${token}
    ...    -H    Content-Type: application/merge-patch+json
    ...    ${url}
    ...    -d    ${patch}
    ...    stderr=STDOUT
    Should Contain    ${result.stdout}    ${expected_fragment}
    Should Contain    ${result.stdout}    Failure

Set Nested Component State
    [Documentation]    Set nested component state in Data Science Cluster (e.g., aigateway.modelsAsAService).
    ...                When enabling (Managed), also sets the parent managementState to Managed in the same
    ...                patch so MaaS cannot be Managed while aigateway is Removed/unset.
    [Arguments]    ${parent_component}    ${nested_component}    ${state}
    ${result} =    Run Process    oc get datascienceclusters.datasciencecluster.opendatahub.io -o name
    ...    shell=true    stderr=STDOUT
    IF    $result.stdout == ""
        FAIL    Can not find datasciencecluster
    END
    ${cluster_name} =    Set Variable    ${result.stdout}
    IF    "${state}" == "Managed"
        ${patch} =    Set Variable
        ...    {"spec":{"components":{"${parent_component}":{"managementState":"Managed","${nested_component}":{"managementState":"Managed"}}}}}
        ${result} =    Run Process    oc patch ${cluster_name} --type merge -p '${patch}'
        ...    shell=true    stderr=STDOUT
    ELSE
        ${patch} =    Set Variable
        ...    {"spec":{"components":{"${parent_component}":{"${nested_component}":{"managementState":"${state}"}}}}}
        ${result} =    Run Process    oc patch ${cluster_name} --type merge -p '${patch}'
        ...    shell=true    stderr=STDOUT
    END
    IF    $result.rc != 0
        FAIL    Can not set ${parent_component}.${nested_component} to ${state}: ${result.stdout}
    END
    Log To Console    Nested component ${parent_component}.${nested_component} state was set to ${state}
    IF    "${state}" == "Managed"
        Log To Console    Parent component ${parent_component} managementState was set to Managed
    END

Get DSC Component State
    [Documentation]    Get component management state
    [Arguments]    ${dsc}    ${component}    ${namespace}

    ${path} =    Get DSC Component Path    ${component}
    ${rc}   ${state}=    Run And Return Rc And Output
    ...    oc get datasciencecluster/${dsc} -n ${namespace} -o 'jsonpath={${path}}'
    Should Be Equal    "${rc}"    "0"    msg=${state}
    Log To Console    Component ${component} state ${state}

    RETURN    ${state}

Get DSC Nested Component State
    [Documentation]    Get nested component management state (e.g., aigateway.modelsAsAService)
    [Arguments]    ${dsc}    ${parent_component}    ${nested_component}    ${namespace}

    ${rc}   ${state}=    Run And Return Rc And Output
    ...    oc get datasciencecluster/${dsc} -n ${namespace} -o 'jsonpath={.spec.components.${parent_component}.${nested_component}.managementState}'
    Should Be Equal    "${rc}"    "0"    msg=${state}
    Log To Console    Nested component ${parent_component}.${nested_component} state ${state}

    RETURN    ${state}

Enable Component
    [Documentation]    Enables a component in Data Science Cluster
    [Arguments]    ${component}
    Set Component State    ${component}    Managed

Disable Component
    [Documentation]    Disable a component in Data Science Cluster
    [Arguments]    ${component}
    Set Component State    ${component}    Removed

Wait Component Ready
    [Documentation]    Wait for DSC cluster component to be ready
    [Arguments]    ${component}
    ${result} =    Run Process    oc get datascienceclusters.datasciencecluster.opendatahub.io -o name
    ...    shell=true    stderr=STDOUT
    IF    $result.stdout == ""
        FAIL    Can not find datasciencecluster
    END
    ${cluster_name} =    Set Variable    ${result.stdout}

    Log To Console    Waiting for ${component} to be ready

    # oc wait "${cluster_name}" --for=condition\=${component}Ready\=true --timeout\=3m
    ${result} =    Run Process    oc wait "${cluster_name}" --for condition\=${component}Ready\=true --timeout\=10m
    ...    shell=true    stderr=STDOUT
    IF    $result.rc != 0
        ${suffix} =  Generate Random String  4  [LOWER]
        ${result_dsc_get} =    Run Process    oc get datascienceclusters.datasciencecluster.opendatahub.io -o yaml > dsc-${component}-dump-${suffix}.yaml
        ...    shell=true    stderr=STDOUT
        IF  ${result_dsc_get.rc} == ${0}     FAIL    Timeout waiting for ${component} to be ready, DSC CR content stored in 'dsc-${component}-dump-${suffix}.yaml'
        FAIL    Timeout waiting for ${component} to be ready, DSC CR cannot be retrieved
    END
    Log To Console    ${component} is ready

Add UI Admin Group To Dashboard Admin
    [Documentation]    Add UI admin group to ODH dashboard admin group [only for odh-nightly]
    ${status} =     Run Keyword And Return Status    Check Group In Cluster    odh-ux-admins
    IF    ${status} == ${TRUE}
              ${rc}  ${output}=    Run And Return Rc And Output
              ...   oc wait --for=condition=ready pod -l app=odh-dashboard -n ${APPLICATIONS_NAMESPACE} --timeout=400s  #robocop: disable
              IF  ${rc} != ${0}     Log    message=Dashboard Pod is not up and running   level=ERROR
              ${rc}  ${output}=    Run And Return Rc And Output
              ...    oc patch OdhDashboardConfig odh-dashboard-config -n ${APPLICATIONS_NAMESPACE} --type merge -p '{"spec":{"groupsConfig":{"adminGroups":"odh-admins,odh-ux-admins"}}}'  #robocop: disable
              IF  ${rc} != ${0}     Log    message=Unable to update the admin config   level=WARN
    END

Install NFS Operator Via Cli
    [Documentation]    Install NFS Operator Via CLI
    ${is_installed} =   Check If Operator Is Installed Via CLI   ${NFS_OP_NAME}
    IF    not ${is_installed}
          Install ISV Operator From OperatorHub Via CLI    operator_name=${NFS_OP_NAME}
             ...    subscription_name=${NFS_SUB_NAME}
             ...    catalog_source_name=${COMMUNITY_OPERATORS_CS}
             ...    channel=${NFS_CHANNEL_NAME}
             ...    namespace=${NFS_OP_NS}
          Wait Until Operator Subscription Last Condition Is
             ...    type=CatalogSourcesUnhealthy    status=False
             ...    reason=AllCatalogSourcesHealthy    subscription_name=${NFS_SUB_NAME}
             ...    retry=150
             ...    namespace=${NFS_OP_NS}
          # Wait for CSV to be ready to ensure CRDs are installed
          Wait Until Csv Is Ready    display_name=${NFS_OP_NAME}
             ...    operators_namespace=${NFS_OP_NS}    timeout=5m
    ELSE
          Log To Console    message=NFS Operator is already installed
    END

Deploy NFS Provisioner
    [Documentation]    Deploy a NFS instance, shared
    ...                Skips deployment only when the NFS StorageClass already exists
    ...                AND a provisioner that provides it is healthy (see the
    ...                Nfs Provisioner Is Healthy keyword). Cluster cleanup jobs do
    ...                not remove the NFS provisioner, so a leftover broken
    ...                provisioner from a previous run must be removed and
    ...                redeployed, otherwise verification PVCs would never bind.
    ...                The mount options patch runs on all paths so a pre-existing
    ...                StorageClass is also configured for NFSv3.
    [Arguments]    ${storage_size}=100G    ${nfs_provisioner_name}=nfs-provisioner
    Set Test Variable    ${STORAGE_SIZE}    ${storage_size}
    Set Test Variable    ${NFS_PROVISIONER_NAME}    ${nfs_provisioner_name}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc get storageclass nfs -o name
    IF    ${rc} != ${0}
        Deploy Fresh NFS Provisioner
    ELSE
        ${is_healthy} =    Nfs Provisioner Is Healthy
        IF    ${is_healthy}
            Log To Console    message=NFS StorageClass nfs exists and provisioner is healthy, skipping deployment
        ELSE
            Log To Console    message=NFS StorageClass nfs exists but provisioner is unhealthy, redeploying
            Remove Stale NFS Provisioner
            Deploy Fresh NFS Provisioner
        END
    END
    Wait Until Keyword Succeeds    10x    30s
    ...    Patch NFS Storage Class Mount Options    storageclass_name=nfs

Deploy Fresh NFS Provisioner
    [Documentation]    Applies the NFSProvisioner CR rendered from the template and
    ...                waits for the provisioner pods to become ready. Reads its
    ...                input from the test variables set by Deploy NFS Provisioner.
    ${default_sc} =    Get Default Storage Class Name
    Set Test Variable    ${STORAGE_CLASS}    ${default_sc}
    Create File From Template    ${RESOURCES_DIRPATH}/nfsprovisioner_template.yaml
    ...    ${RESOURCES_DIRPATH}/nfsprovisioner_cr.yaml
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc apply -f ${RESOURCES_DIRPATH}/nfsprovisioner_cr.yaml
    Should Be Equal As Integers    ${rc}    0    msg=Failed to apply NFS provisioner CR: ${output}
    Log    ${output}    console=yes
    Wait For Pods To Be Ready    label_selector=nfsprovisioner_cr=${NFS_PROVISIONER_NAME}
    ...    namespace=${NFS_OP_NS}

Nfs Provisioner Is Healthy
    [Documentation]    Returns TRUE when at least one pod of an NFSProvisioner CR
    ...                that provides the nfs StorageClass becomes ready within the
    ...                deadline. Pods are re-listed on every iteration so a pod that
    ...                becomes ready late is still detected, and the check keeps
    ...                polling while the provisioner has no pods yet (its pod may
    ...                still be created or restarting) instead of failing early.
    ...                Readiness is probed with a non-blocking oc wait under one
    ...                shared deadline instead of per-pod timeouts, so a single
    ...                stuck pod cannot consume the whole check.
    WHILE    True    limit=90 seconds    on_limit=pass
        ${pods} =    Get Nfs Provisioner Pods
        IF    not ${pods}
            Log To Console    message=No NFS provisioner pods found yet, retrying
        ELSE
            FOR    ${pod}    IN    @{pods}
                ${pod_name}    ${pod_namespace} =    Set Variable    ${pod}
                ${rc} =    Run And Return Rc
                ...    oc wait pod ${pod_name} -n ${pod_namespace} --for=condition=Ready --timeout=0
                IF    ${rc} == ${0}    RETURN    ${TRUE}
            END
        END
        Sleep    5s
    END
    Log To Console    message=NFS provisioner pods not ready in 90 seconds
    RETURN    ${FALSE}

Get Nfs Provisioner Pods
    [Documentation]    Returns pods managed by NFSProvisioner CRs that provide the
    ...                nfs StorageClass (spec.scForNFS == nfs), as (name, namespace)
    ...                pairs. The operator labels each CR's pods with
    ...                nfsprovisioner_cr=<cr-name>, so pods from unrelated
    ...                NFSProvisioner CRs are excluded. Returns an empty list when
    ...                no matching CR or pod exists.
    ${nfs_crs} =    Get Nfs Provisioner CRs
    ${pods} =    Create List
    FOR    ${cr}    IN    @{nfs_crs}
        ${cr_name}    ${cr_namespace} =    Set Variable    ${cr}
        ${rc}    ${output} =    Run And Return Rc And Output
        ...    oc get pod -l nfsprovisioner_cr=${cr_name} -n ${cr_namespace} -o name
        Should Be Equal As Integers    ${rc}    0    msg=Failed to list pods of NFSProvisioner CR ${cr_name}: ${output}
        ${cr_pods} =    Evaluate
        ...    [[p.split("/")[-1], """${cr_namespace}"""] for p in """${output}""".splitlines() if p.strip()]
        Append To List    ${pods}    @{cr_pods}
    END
    RETURN    ${pods}

Get Nfs Provisioner CRs
    [Documentation]    Returns the NFSProvisioner CRs that provide the nfs
    ...                StorageClass (spec.scForNFS == nfs), as (name, namespace)
    ...                pairs. Returns an empty list when no matching CR exists.
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc get nfsprovisioner -A -o custom-columns=NAME:.metadata.name,NS:.metadata.namespace --no-headers
    Should Be Equal As Integers    ${rc}    0    msg=Failed to list NFSProvisioner CRs: ${output}
    ${crs} =    Evaluate    [tuple(line.split()) for line in """${output}""".splitlines() if line.strip()]
    ${nfs_crs} =    Create List
    FOR    ${cr}    IN    @{crs}
        ${cr_name}    ${cr_namespace} =    Set Variable    ${cr}
        ${rc}    ${sc} =    Run And Return Rc And Output
        ...    oc get nfsprovisioner ${cr_name} -n ${cr_namespace} -o jsonpath={.spec.scForNFS}
        Should Be Equal As Integers    ${rc}    0    msg=Failed to get NFSProvisioner CR ${cr_name}: ${sc}
        IF    '${sc}'.strip() == 'nfs'    Append To List    ${nfs_crs}    ${cr}
    END
    RETURN    ${nfs_crs}

Remove Stale NFS Provisioner
    [Documentation]    Removes the stale NFS provisioner (NFSProvisioner CRs that
    ...                provide the nfs StorageClass, their pods and the leftover
    ...                StorageClass) so a fresh provisioner can be deployed from the
    ...                template. NFSProvisioner CRs serving other StorageClasses are
    ...                left untouched.
    ${nfs_crs} =    Get Nfs Provisioner CRs
    FOR    ${cr}    IN    @{nfs_crs}
        ${cr_name}    ${cr_namespace} =    Set Variable    ${cr}
        ${rc}    ${output} =    Run And Return Rc And Output
        ...    oc delete nfsprovisioner ${cr_name} -n ${cr_namespace} --ignore-not-found
        Should Be Equal As Integers    ${rc}    0    msg=Failed to delete NFSProvisioner CR ${cr_name}: ${output}
        Wait Until Keyword Succeeds    10x    30s    Nfs Provisioner Pods Are Removed
        ...    cr_name=${cr_name}    cr_namespace=${cr_namespace}
    END
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc delete storageclass nfs --ignore-not-found
    Should Be Equal As Integers    ${rc}    0    msg=Failed to delete StorageClass nfs: ${output}

Nfs Provisioner Pods Are Removed
    [Documentation]    Fails while pods of the given NFSProvisioner CR still exist.
    [Arguments]    ${cr_name}    ${cr_namespace}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc get pod -l nfsprovisioner_cr=${cr_name} -n ${cr_namespace} -o name
    Should Be Equal As Integers    ${rc}    0    msg=Failed to list pods of NFSProvisioner CR ${cr_name}: ${output}
    Should Be Empty    ${output.strip()}    msg=NFS provisioner pods of CR ${cr_name} still present: ${output}

Patch NFS Storage Class Mount Options
    [Documentation]    Patch NFS StorageClass mount options to force NFSv3
    [Arguments]    ${storageclass_name}=nfs
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc patch storageclass ${storageclass_name} -p '{"mountOptions":["nfsvers=3"]}'
    Should Be Equal As Integers    ${rc}    0    msg=Failed to patch StorageClass ${storageclass_name}: ${output}
    Log    ${output}    console=yes

Verify NFS Storage Class
    [Documentation]    Verifies the NFS StorageClass can provision and bind a ReadWriteMany claim.
    ...                Uses a run-specific PVC name so concurrent invocations do not
    ...                interfere; stale verification PVCs from earlier runs are
    ...                removed by label. The PVC is deleted at the end of the keyword.
    [Arguments]    ${storageclass_name}=nfs    ${pvc_size}=1Gi    ${timeout}=5m
    ${epoch} =    Get Time    epoch
    ${pvc_name} =    Set Variable    nfs-storage-verify-${epoch}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc delete pvc -l app=nfs-storage-verify -n ${NFS_OP_NS} --ignore-not-found
    Should Be Equal As Integers    ${rc}    0    msg=Failed to clean up stale verification PVCs: ${output}
    Set Test Variable    ${storageclass_name}
    Set Test Variable    ${pvc_name}
    Set Test Variable    ${pvc_size}
    Create File From Template    ${RESOURCES_DIRPATH}/nfs_storage_verify_pvc_template.yaml
    ...    ${RESOURCES_DIRPATH}/nfs_storage_verify_pvc.yaml
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc apply -f ${RESOURCES_DIRPATH}/nfs_storage_verify_pvc.yaml -n ${NFS_OP_NS}
    Should Be Equal As Integers    ${rc}    0    msg=Failed to create verification PVC: ${output}
    ${wait_rc}    ${wait_output} =    Run And Return Rc And Output
    ...    oc wait pvc ${pvc_name} -n ${NFS_OP_NS} --for=jsonpath='{.status.phase}'=Bound --timeout=${timeout}
    IF    ${wait_rc} != ${0}
        Log NFS Storage Diagnostics    pvc_name=${pvc_name}
    END
    ${rc}    ${delete_output} =    Run And Return Rc And Output
    ...    oc delete pvc ${pvc_name} -n ${NFS_OP_NS} --ignore-not-found
    Should Be Equal As Integers    ${rc}    0    msg=Failed to delete verification PVC: ${delete_output}
    Should Be Equal As Integers    ${wait_rc}    0    msg=Verification PVC did not reach Bound state: ${wait_output}
    Log    ${wait_output}    console=yes

Log NFS Storage Diagnostics
    [Documentation]    Logs PVC details and events plus NFS provisioner pod status to
    ...                help diagnose why the verification PVC did not bind.
    [Arguments]    ${pvc_name}
    ${output} =    Run    oc describe pvc ${pvc_name} -n ${NFS_OP_NS}
    Log    ${output}    console=yes
    ${output} =    Run    oc get events -n ${NFS_OP_NS} --sort-by=.lastTimestamp
    Log    ${output}    console=yes
    ${output} =    Run    oc get pods -l app=nfs-provisioner -n ${NFS_OP_NS} -o wide
    Log    ${output}    console=yes

Configure Gateway API
    [Documentation]    Configure Gateway API for KServe inference traffic routing
    Log To Console    Configuring Gateway API for KServe
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    bash tasks/Resources/Gateway/configure_gateway.sh
    Log To Console    ${output}
    Should Be Equal As Integers    ${rc}    0    msg=Error configuring Gateway for KServe

Get Worker Node Names For Model Cache
    [Documentation]    Fetch first 2 worker node names for modelCache.
    ${cmd} =    Set Variable
    ...    oc get nodes -l node-role.kubernetes.io/worker= --no-headers -o custom-columns=":metadata.name" | head -2    #robocop:disable
    ${rc}    ${output} =    Run And Return Rc And Output    ${cmd}
    Should Be Equal As Integers    ${rc}    0    msg=Failed to fetch worker node names
    Should Not Be Empty    ${output}    msg=No worker nodes found in the cluster
    Log To Console    Fetched worker node names for modelCache: ${output}
    RETURN    ${output}

Add Model Cache Config To DSC Yaml
    [Documentation]    Inject modelCache into DSC YAML at create time (2 nodes, 1Gi).
    [Arguments]    ${dsc_yaml_path}
    ${node_names} =    Get Worker Node Names For Model Cache
    Log To Console    Adding modelCache config with worker nodes: ${node_names}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    yq -i '.spec.components.kserve.modelCache.cacheSize = "1Gi" | .spec.components.kserve.modelCache.managementState = "Managed"' ${dsc_yaml_path}    #robocop:disable
    Should Be Equal As Integers    ${rc}    0    msg=Failed to add modelCache config: ${output}
    Add Node Names To Model Cache Yaml    ${dsc_yaml_path}    ${node_names}

Add Node Names To Model Cache Yaml
    [Documentation]    Add worker node names to modelCache.nodeNames in DSC YAML
    [Arguments]    ${dsc_yaml_path}    ${node_names}
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    yq -i '.spec.components.kserve.modelCache.nodeNames = []' ${dsc_yaml_path}
    Should Be Equal As Integers    ${rc}    0    msg=Failed to initialize nodeNames: ${output}
    @{nodes} =    Split String    ${node_names}    \n
    FOR    ${node}    IN    @{nodes}
        ${node} =    Strip String    ${node}
        IF    "${node}" != "${EMPTY}"
            ${rc}    ${output} =    Run And Return Rc And Output
            ...    yq -i '.spec.components.kserve.modelCache.nodeNames += ["${node}"]' ${dsc_yaml_path}
            Should Be Equal As Integers    ${rc}    0    msg=Failed to add node ${node}: ${output}
        END
    END

Configure MaaS Gateway API
    [Documentation]    Configure Gateway API for MaaS traffic routing
    ${arch_type} =    Get Node Architecture
    IF    '${arch_type}' in ['s390x', 'ppc64le']
        Log    Skipping MaaS Gateway API installation for ${arch_type} architecture    console=yes
        RETURN
    END
    Log To Console    Configuring Gateway API for MaaS
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    bash tasks/Resources/Gateway/configure_maas_gateway.sh
    Log To Console    ${output}
    Should Be Equal As Integers    ${rc}    0    msg=Error configuring Gateway for MaaS

Configure MaaS Database
    [Documentation]    Provision PostgreSQL and maas-db-config secret required by maas-api
    ${arch_type} =    Get Node Architecture
    IF    '${arch_type}' in ['s390x', 'ppc64le']
        Log    Skipping MaaS Database installation for ${arch_type} architecture    console=yes
        RETURN
    END
    Log To Console    Provisioning MaaS PostgreSQL prerequisites
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    bash tasks/Resources/Database/configure_maas_postgres.sh --namespace ${APPLICATIONS_NAMESPACE}
    Log To Console    ${output}
    Should Be Equal As Integers    ${rc}    0    msg=Error provisioning MaaS PostgreSQL prerequisites
