*** Settings ***
Documentation     This is a resource file for running Drift Metrics.
Suite Setup       Prepare TrustyAi-tests Test Suite
Suite Teardown    Teardown TrustyAi-tests Test Suite
Library           OperatingSystem
Library           Process
Resource          ../../Resources/Common.robot
Resource          ../../Resources/RHOSi.resource


*** Variables ***
${TRUSTYAI-TESTS_URL}                 %{TRUSTYAI-TESTS-URL=https://github.com/trustyai-explainability/trustyai-tests}
${TRUSTYAI-TESTS_DIR}                 trustyai-tests
${GIT_BRANCH}                         main
${VIRTUAL_ENV_NAME}                   drift_venv
${TESTS_FOLDER}                       drift
${LOG_OUTPUT_FILE}                    drift_test.txt


*** Test Cases ***
Run Drift Metrics Tests
    [Documentation]    Verifies that the Drift metrics are available for a deployed model
    [Tags]    RHOAIENG-8163     Smoke     AutomationBug
    Run Drift Pytest Framework


*** Keywords ***
Prepare TrustyAi-tests Test Suite
    [Documentation]    Prepare trustyai-tests E2E Test Suite
    Log To Console    "Prepare Test Suite"
    ${TRUSTY} =    Is Component Enabled    trustyai    ${DSC_NAME}
    IF    "${TRUSTY}" == "false"    Enable Component    trustyai
    Drift Setup
    RHOSi Setup

Teardown TrustyAi-tests Test Suite
    [Documentation]    TrustyAi-tests Test Suite
    Cleanup TrustyAI-Tests Setup
    RHOSi Teardown

Drift Setup
    [Documentation]   Setup for Drift tests
    Log To Console     "Cloning ${TRUSTYAI-TESTS_DIR} repo"
    Common.Clone Git Repository    ${TRUSTYAI-TESTS_URL}    ${GIT_BRANCH}    ${TRUSTYAI-TESTS_DIR}
    ${return_code}    ${output}    Run And Return Rc And Output   cd ${TRUSTYAI-TESTS_DIR}
    Should Be Equal As Integers  ${return_code}   0   msg=Error detected while cloning git repo
    ${result} =    Run Process  virtualenv -p python3 ${VIRTUAL_ENV_NAME}
    ...    shell=true    stderr=STDOUT
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0
        FAIL    Unable to setup Python virtual environment
    END
    Install MariaDB Operator For Drift Tests

Install MariaDB Operator For Drift Tests
    [Documentation]    Installs the mariadb-operator OLM subscription and the MariadbOperator CR that
    ...                the drift DB tests require. Upstream trustyai-tests does this in
    ...                setup/setup_cluster.py, but the ods-ci drift flow only cloned the repo and never
    ...                ran that setup, so every DB-flavored drift test errored with "Couldn't find
    ...                MariaDB in k8s.mariadb.com api group" (rhoai-test-flow #18798/#18816/#18819/#18820).
    ...                Idempotent: skips when the MariaDB CRD is already served.
    ${rc}    ${output}=    Run And Return Rc And Output    oc get crd mariadbs.mariadb.mmontes.io
    IF    ${rc} == 0
        Log To Console    MariaDB CRD already present; skipping mariadb-operator installation
        RETURN
    END
    ${subscription_json}=    Set Variable    {"apiVersion":"operators.coreos.com/v1alpha1","kind":"Subscription","metadata":{"name":"mariadb-operator","namespace":"openshift-operators"},"spec":{"channel":"alpha","name":"mariadb-operator","source":"community-operators","sourceNamespace":"openshift-marketplace","startingCSV":"mariadb-operator.v0.37.1","installPlanApproval":"Automatic"}}
    Create File    ${TRUSTYAI-TESTS_DIR}/mariadb-subscription.json    ${subscription_json}
    ${rc}    ${output}=    Run And Return Rc And Output    oc apply -f ${TRUSTYAI-TESTS_DIR}/mariadb-subscription.json
    Should Be Equal As Integers    ${rc}    0    msg=Failed to create the mariadb-operator Subscription: ${output}
    Wait Until Keyword Succeeds    20 times    30s    Mariadb CSV Phase Should Be    Succeeded
    ${rc}    ${output}=    Run And Return Rc And Output    oc apply -f ${TRUSTYAI-TESTS_DIR}/trustyai_tests/manifests/mariadb-operator.yaml -n openshift-operators
    Should Be Equal As Integers    ${rc}    0    msg=Failed to create the MariadbOperator CR: ${output}
    Wait Until Keyword Succeeds    20 times    30s    Mariadb Operator Should Be Deployed
    Log To Console    mariadb-operator installed and Deployed

Mariadb CSV Phase Should Be
    [Documentation]    Reads the mariadb-operator CSV phase and asserts it matches the expected one.
    [Arguments]    ${expected_phase}
    ${rc}    ${output}=    Run And Return Rc And Output    oc get csv mariadb-operator.v0.37.1 -n openshift-operators -o jsonpath='{.status.phase}'
    Should Be Equal As Integers    ${rc}    0    msg=Failed to read the mariadb-operator CSV: ${output}
    Should Be Equal    ${output}    ${expected_phase}    msg=mariadb-operator CSV phase is '${output}', expected '${expected_phase}'

Mariadb Operator Should Be Deployed
    [Documentation]    Reads the MariadbOperator CR Deployed condition and asserts it is True.
    ${rc}    ${output}=    Run And Return Rc And Output    oc get mariadboperator mariadb-operator -n openshift-operators -o jsonpath='{.status.conditions[?(@.type=="Deployed")].status}'
    Should Be Equal As Integers    ${rc}    0    msg=Failed to read the MariadbOperator CR status: ${output}
    Should Be Equal    ${output}    True    msg=MariadbOperator Deployed condition is '${output}', expected 'True'

Cleanup TrustyAI-Tests Setup
    [Documentation]   cleanup trustyai-tests repository cloned
    Log To Console     "Removing Python virtual environment ${VIRTUAL_ENV_NAME}"
    ${result} =    Run Process  rm -rf ${VIRTUAL_ENV_NAME}
    ...    shell=true    stderr=STDOUT
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0     FAIL   Unable to cleanup Python virtual environment
    Log To Console     "Removing directory ${TRUSTYAI-TESTS_DIR}"
    Remove Directory        ${TRUSTYAI-TESTS_DIR}    recursive=True

Run Drift Pytest Framework
    [Documentation]    Run Drift tests using poetry
    Log To Console    Running Drift tests using pytest
    ${result} =    Run Process  source ${VIRTUAL_ENV_NAME}/bin/activate && cd ${TRUSTYAI-TESTS_DIR} && poetry install && poetry run pytest -v -s ./trustyai_tests/tests/${TESTS_FOLDER}/ && deactivate     # robocop: disable:line-too-long
    ...    shell=true     stderr=STDOUT     stdout=${LOG_OUTPUT_FILE}
    Log To Console    ${result.stdout}
    IF    ${result.rc} != 0    FAIL    Tests failed due to ${result.stdout} failed
