*** Settings ***
Documentation    This is a resource file for Distributed Workloads.
Library          OperatingSystem
Library          Process
Resource         ../../../../tasks/Resources/RHODS_OLM/install/oc_install.robot


*** Variables ***
${FEATURE-STORE-RELEASE-TAG}             release-3.7-ea.1
${FEATURE-STORE_DIR}                     feature-store
${FEAST-MODULE-OPERATOR_DIR}             feast-modular-operator
${FEATURE-STORE_REPO_URL}                %{FEATURE-STORE_REPO_URL=https://github.com/opendatahub-io/feast.git}
${NOTEBOOK_IMAGE}                        quay.io/rhoai/odh-workbench-jupyter-datascience-cpu-py312-rhel9@sha256:cfa6b0295b8ba803720739810b3661183fbc1c2b96a19f3ca9a4a5791ac8e89c
${FEAST_VERSION}                         0.69.0
${FEAST_NOTEBOOK_VERSION}                0.67.0+rhaiv.1
${FEAST-MODULE-OPERATOR_REPO_URL}        %{FEAST-MODULE-OPERATOR_REPO_URL=https://github.com/opendatahub-io/feast-module-operator.git}
${FEAST_PLATFORM_VERSION}                3.7.0-ea.1
${DSC_NAME}                              default-dsc
${FEAST_MCP_CONTAINER_NAME}              mcpserver


*** Keywords ***
Prepare Feature Store Test Suite
    [Documentation]   Prepare Feature store setup by enabling component
    RHOSi Setup
    ${management_state}=    Get DSC Component State    ${DSC_NAME}    feastoperator    ${OPERATOR_NAMESPACE}
    IF    "${management_state}" != "Managed"
        Enable Component    feastoperator
        Wait Component Ready    feastoperator
    END

Prepare Feast E2E Test Suite
    [Documentation]    Prepare Feast E2E Test Suite
    Log To Console    Preparing Feast E2E Test Suite
    Log To Console    "Cloning Git reposiotory ${FEATURE-STORE_REPO_URL}"
    Common.Clone Git Repository    ${FEATURE-STORE_REPO_URL}    ${FEATURE-STORE-RELEASE-TAG}    ${FEATURE-STORE_DIR}
    Prepare Feature Store Test Suite
    Skip If Component Is Not Enabled     feastoperator

Teardown Feast E2E Test Suite
    [Documentation]   Cleanup directory and Feast E2E Test Suite
    Log To Console     "Removing directory ${FEATURE-STORE_DIR}"
    Remove Directory        ${FEATURE-STORE_DIR}    recursive=True

Prepare Feast Modular Operator E2E Test Suite
    [Documentation]    Prepare Feast E2E Test Suite
    Log To Console    Preparing Feast E2E Test Suite
    Log To Console    "Cloning Git reposiotory ${FEAST-MODULE-OPERATOR_REPO_URL}"
    Common.Clone Git Repository    ${FEAST-MODULE-OPERATOR_REPO_URL}    ${FEATURE-STORE-RELEASE-TAG}    ${FEAST-MODULE-OPERATOR_DIR}
    Prepare Feature Store Test Suite
    Skip If Component Is Not Enabled     feastoperator

Teardown Feast Modular Operator E2E Test Suite
    [Documentation]   Cleanup directory and Feast E2E Test Suite
    Log To Console     "Removing directory ${FEAST-MODULE-OPERATOR_DIR}"
    Remove Directory        ${FEAST-MODULE-OPERATOR_DIR}    recursive=True

Ensure Kueue Unmanaged For Feast Ray Offline Store Test
    [Documentation]    Ensure Kueue is Unmanaged for Feast tests
    ${kueue_state}=    Get DSC Component State    ${DSC_NAME}    kueue    ${OPERATOR_NAMESPACE}
    Set Test Variable    ${KUEUE_STATE_BEFORE_FEAST}    ${kueue_state}
    IF    "${kueue_state}" != "Unmanaged"
        Log To Console    Setting Kueue component to Unmanaged for Feast test
        Set Component State    kueue    Unmanaged
    END

Restore Kueue State After Feast Ray Offline Store Test
    [Documentation]    Restore Kueue state if changed for Feast tests
    IF    "${KUEUE_STATE_BEFORE_FEAST}" != "Unmanaged"
        Log To Console    Restoring Kueue component to Removed state after Feast test
        Set Component State    kueue    Removed
    END

Run Feast Operator E2E Test
    [Documentation]   Run feast operator e2e test
    [Arguments]   ${TEST_NAME}    ${TEST_TYPE}
    Log To Console    "Running feature-store operator e2e test: ${TEST_NAME}"
    ${command}=    Set Variable    cd ${FEATURE-STORE_DIR}/infra/feast-operator && git checkout ${FEATURE-STORE-RELEASE-TAG} && git branch && go test -timeout 10m ./test/${TEST_TYPE}/ -v -ginkgo.focus=${TEST_NAME}
    ${result}=    Run Process    ${command}
    ...    shell=true
    ...    timeout=10 min
    ...    env:RUN_ON_OPENSHIFT_CI=true
    ...    stderr=STDOUT
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0
        FAIL    Running test ${TEST_NAME} failed
    END

Run Feast Operator Upgrade Test
    [Documentation]   Run feast operator Upgrade test.
    ...    On disconnected, pass MinIO endpoint and pod CA path
    ...    (/etc/pki/tls/custom-certs/odh-ca-bundle.crt); leave empty on connected AWS.
    [Arguments]   ${TEST_NAME}
    Log To Console    "Running feature-store operator Upgrade test: ${TEST_NAME}"
    ${s3_ca_pem}=    Evaluate    $S3.get("AWS_CA_BUNDLE", "")
    ${s3_endpoint}=    Evaluate    $S3.get("AWS_DEFAULT_ENDPOINT", "")
    ${feast_s3_endpoint}=    Set Variable    ${EMPTY}
    ${feast_aws_ca_bundle}=    Set Variable    ${EMPTY}
    # Disconnected signal: MinIO PEM present and/or endpoint is not public AWS S3.
    IF    $s3_ca_pem or ($s3_endpoint and "amazonaws.com" not in $s3_endpoint.lower())
        ${feast_s3_endpoint}=    Set Variable    ${s3_endpoint}
        # Path inside Feast pods (operator mounts odh-trusted-ca-bundle); not PEM text.
        ${feast_aws_ca_bundle}=    Set Variable    /etc/pki/tls/custom-certs/odh-ca-bundle.crt
    END
    ${command}=    Set Variable    cd ${FEATURE-STORE_DIR}/infra/feast-operator && git fetch origin && git checkout ${FEATURE-STORE-RELEASE-TAG} && git branch && go test -timeout 10m ./test/e2e_rhoai/ -v -ginkgo.focus=${TEST_NAME}
    ${result}=    Run Process    ${command}
    ...    shell=true
    ...    timeout=10 min
    ...    env:RUN_ON_OPENSHIFT_CI=true
    ...    env:AWS_ACCESS_KEY_ID=${S3.AWS_ACCESS_KEY_ID}
    ...    env:AWS_SECRET_ACCESS_KEY=${S3.AWS_SECRET_ACCESS_KEY}
    ...    env:AWS_DEFAULT_REGION=${S3.BUCKET_1.REGION}
    ...    env:AWS_S3_BUCKET=${S3.BUCKET_1.NAME}
    ...    env:FEAST_S3_ENDPOINT_URL=${feast_s3_endpoint}
    ...    env:AWS_DEFAULT_ENDPOINT=${feast_s3_endpoint}
    ...    env:AWS_CA_BUNDLE=${feast_aws_ca_bundle}
    ...    stderr=STDOUT
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0
        FAIL    Running test ${TEST_NAME} failed
    END

Run Feast Notebook Test
    [Documentation]    Run feast Notebook test
    [Arguments]   ${TEST_NAME}
    Log To Console    "Running feature-store Notebook test: ${TEST_NAME}"
    ${cluster_auth_value}=    Get Variable Value    ${CLUSTER_AUTH}    ${EMPTY}
    IF  "${cluster_auth_value}" == "oidc"
        ${token}=    Get Oidc Token
        ...      ${CLUSTER_OIDC_ISSUER}
        ...      ${TEST_USER.USERNAME}
        ...      ${TEST_USER.PASSWORD}
        Should Not Be Empty    ${token}
    ELSE
        ${token}=    Set Variable    ${EMPTY}
    END
    ${command}=    Set Variable    cd ${FEATURE-STORE_DIR}/infra/feast-operator && git fetch origin && git checkout ${FEATURE-STORE-RELEASE-TAG} && git branch && go test -timeout 15m ./test/e2e_rhoai/ -v -ginkgo.focus=${TEST_NAME}
    ${result}=    Run Process    ${command}
    ...    shell=true
    ...    stderr=STDOUT
    ...    timeout=15 min
    ...    env:RUN_ON_OPENSHIFT_CI=true
    ...    env:NOTEBOOK_IMAGE=${NOTEBOOK_IMAGE}
    ...    env:FEAST_VERSION=${FEAST_NOTEBOOK_VERSION}
    ...    env:APPLICATIONS_NAMESPACE=${APPLICATIONS_NAMESPACE}
    ...    env:PIP_INDEX_URL=${PIP_INDEX_URL}
    ...    env:PIP_TRUSTED_HOST=${PIP_TRUSTED_HOST}
    ...    env:TOKEN=${token}
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0
        FAIL    Running test ${TEST_NAME} failed
    END

Create Feast Instance
    [Documentation]    Create Simple Feature store instance
    [Arguments]   ${namespace}    ${feast_instance_name}    ${feast_cr_file}
    Log To Console    Creating Feast Instance ${feast_instance_name}
    ${rc}=    Run And Return Rc    sed -e "s/\\$NAMESPACE/${namespace}/g" -e "s/\\$FEAST_PROJECT_NAME/${feast_instance_name}/g" ${feast_cr_file} | oc apply -f -
    IF    ${rc} != 0
        FAIL    Creating Feast instance failed
    ELSE
        Set Global Variable    ${FEAST_INSTANCES_CREATED}   True
    END

Delete Feast Instance And Project
    [Documentation]    Delete the Feast instance and its project. Skip the cleanup when the test
    ...    failed before it created them (FEAST_INSTANCES_CREATED is not True)
    [Arguments]   ${namespace}    ${feast_instance_name}
    Log To Console    Delete Feast Instance and Project
    IF    ${FEAST_INSTANCES_CREATED} == True
        Log To Console    Deleting Feast Instance : ${feast_instance_name}
        Run    oc delete FeatureStore ${feast_instance_name} -n ${namespace}
        Run    oc delete project ${namespace}
    ELSE
        Log To Console    Feast instance and project ${namespace} were not created, nothing to delete
    END

Get Feature Server Image Reference
    [Documentation]    Get Feature server image reference
    Log To Console    Fetching Feature Server Image reference
    ${rc}   ${featureServerImage}=    Run And Return Rc And Output
    ...    oc get csv ${OPERATOR_NAME}.${RHODS_VERSION} -n ${OPERATOR_NAMESPACE} -o jsonpath="{.spec.relatedImages[?(@.name=='odh_feature_server_image')].image}"
    Should Be Equal As Integers    ${rc}    0    msg=${featureServerImage}
    ${featureServerImage}=    Split String    ${featureServerImage}    ${SPACE}
    ${featureServerImageStr}=    Catenate    SEPARATOR=    @{featureServerImage}
    RETURN    ${featureServerImageStr}

Check Feast Instance Pod Images Pull Path Is Correct
    [Documentation]    Check Feast Instance Pod Images Pull Path Is Correct
    [Arguments]   ${namespace}    ${deployment_name}    ${image_pull_path}
    ${featureServerImage}=    Get Feature Server Image Reference

    ${rc}   ${images}=    Run And Return Rc And Output
    ...    oc get deployment/${deployment_name} -n ${namespace} -o jsonpath="{..image}"
    Should Be Equal As Integers    ${rc}    0    msg=${images}
    ${images}=    Split String    ${images}    ${SPACE}

    FOR  ${image}    IN    @{images}
        Log To Console    Check deployment ${deployment_name} pull path for image ${featureServerImage}
        Run Keyword And Continue On Failure
        ...    Should Start With    ${image}   ${image_pull_path}    msg=Deployment image pull path ${image} does not start with ${image_pull_path}
        IF    "${PRODUCT}" == "RHODS"
            Run Keyword And Continue On Failure
                ...    Should Match Regexp    ${image}    @sha256:[a-f0-9]{64}$    msg=Deployment image pull path ${image} does not contain sha256 digest
            Run Keyword And Continue On Failure
            ...    Should Be Equal As Strings    ${featureServerImage}    ${image}
        END
    END

Run Feast Module Operator Test
    [Documentation]   Run feast modular operator Go test against the cluster
    [Arguments]   ${TEST_NAME}    ${TEST_TYPE}
    Log To Console    "Running feast modular operator ${TEST_TYPE} test: ${TEST_NAME}"
    # Prefer committed vendor/ (offline). Fall back to go mod download only when vendor/ is absent.
    ${command}=    Catenate    SEPARATOR=${\n}
    ...    cd ${FEAST-MODULE-OPERATOR_DIR}
    ...    git fetch origin
    ...    git checkout ${FEATURE-STORE-RELEASE-TAG}
    ...    git branch --show-current
    ...    if [ -d vendor ]; then
    ...      export GOFLAGS="-mod=vendor" GOPROXY=off GOSUMDB=off
    ...      echo "Using vendor/ (offline)"
    ...    else
    ...      echo "No vendor/; running go mod download"
    ...      go mod download
    ...    fi
    ...    go test -count=1 -tags=${TEST_TYPE} -timeout 5m ./test/${TEST_TYPE}/ -v -run ${TEST_NAME}
    ${result}=    Run Process    ${command}
    ...    shell=true
    ...    timeout=15 min
    ...    env:OPERATOR_NAMESPACE=${APPLICATIONS_NAMESPACE}
    ...    env:APPLICATIONS_NAMESPACE=${APPLICATIONS_NAMESPACE}
    ...    env:FEAST_VERSION=${FEAST_VERSION}
    ...    env:FEAST_OPERATOR_PLATFORM_VERSION=${FEAST_PLATFORM_VERSION}
    ...    stderr=STDOUT
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0
        FAIL    Running feast modular operator test ${TEST_NAME} failed
    END

Run Feast Module Operator E2E Upgrade Test
    [Documentation]   Run feast modular operator upgrade test
    [Arguments]   ${TEST_TYPE}
    Log To Console    "Running feast modular operator ${TEST_TYPE} upgrade test"
    ${command}=    Set Variable    cd ${FEAST-MODULE-OPERATOR_DIR} && go test ./test/e2e/upgrade/${TEST_TYPE}/ -v -tags=e2e -timeout 3m
    ${result}=    Run Process    ${command}
    ...    shell=true
    ...    timeout=10 min
    ...    env:FEAST_VERSION=${FEAST_VERSION}
    ...    env:FEAST_OPERATOR_PLATFORM_VERSION=${FEAST_PLATFORM_VERSION}
    ...    env:APPLICATIONS_NAMESPACE=${APPLICATIONS_NAMESPACE}
    ...    stderr=STDOUT
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0
        FAIL    Running feast modular operator ${TEST_TYPE} upgrade test failed
    END

Feast CRD Should Have MCP Server Field
    [Documentation]    Check that the FeatureStore CRD exists and has the spec.services.mcpServer field
    ${rc}    ${out}=    Run And Return Rc And Output    oc get crd featurestores.feast.dev
    Should Be Equal As Integers    ${rc}    0    msg=FeatureStore CRD not found: ${out}
    ${jsonpath}=    Catenate    SEPARATOR=
    ...    {.spec.versions[?(@.name=="v1")].schema.openAPIV3Schema
    ...    .properties.spec.properties.services.properties.mcpServer.type}
    ${rc}    ${out}=    Run And Return Rc And Output
    ...    oc get crd featurestores.feast.dev -o jsonpath='${jsonpath}'
    Should Be Equal As Integers    ${rc}    0    msg=${out}
    Should Be Equal As Strings    ${out}    object
    ...    msg=FeatureStore CRD has no spec.services.mcpServer field, the installed operator has no MCP server support

Feast MCP Server Condition Should Be True
    [Documentation]    Check that the McpServer condition of the FeatureStore is True
    [Arguments]    ${namespace}    ${feast_instance_name}
    ${command}=    Catenate    oc get featurestore ${feast_instance_name} -n ${namespace}
    ...    -o jsonpath='{.status.conditions[?(@.type=="McpServer")].status}'
    ${rc}    ${status}=    Run And Return Rc And Output    ${command}
    Should Be Equal As Integers    ${rc}    0    msg=${status}
    Should Be Equal As Strings    ${status}    True    msg=McpServer condition is not True

Feast MCP Server Container Should Be Ready
    [Documentation]    Check that the Feast pod has a ready MCP server container
    [Arguments]    ${namespace}    ${feast_instance_name}
    ${jsonpath}=    Catenate    SEPARATOR=
    ...    {.items[*].status.containerStatuses[?(@.name=="${FEAST_MCP_CONTAINER_NAME}")].ready}
    ${rc}    ${ready}=    Run And Return Rc And Output
    ...    oc get pods -l feast.dev/name=${feast_instance_name} -n ${namespace} -o jsonpath='${jsonpath}'
    Should Be Equal As Integers    ${rc}    0    msg=${ready}
    Should Be Equal As Strings    ${ready}    true    msg=MCP server container is missing or not ready
