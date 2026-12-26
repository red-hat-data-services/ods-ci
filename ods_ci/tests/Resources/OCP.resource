*** Settings ***
Documentation  Set of Keywords for OCP checks
Library    OperatingSystem
Library    OpenShiftLibrary
Resource   Page/OCPDashboard/Pods/Pods.robot


*** Keywords ***
Get Ocp Cluster Version
    [Documentation]  Retrieves the OCP Cluster version, in a X.Y.Z format
    ${rc}    ${out}=    Run And Return Rc And Output
    ...    oc get clusterversion version -o jsonpath='{.status.desired.version}'
    IF    ${rc} != ${0}
        Fail    msg=Cannot retrieve OCP cluster version.
    END

    RETURN   ${out}

Verify DaemonSet Status
    [Documentation]  Verifies that a DaemonSet exists, and that the number
    ...    of available pods matches the number of desired pods
    [Arguments]  ${label}  ${dsname}
    @{ds_obj} =  OpenShiftLibrary.Oc Get  kind=DaemonSet  label_selector=${label}
    &{ds_obj_dictionary} =  Set Variable  ${ds_obj}[0]
    Should Match  ${ds_obj_dictionary.metadata.name}  ${dsname}
    Should Be Equal  ${ds_obj_dictionary.status.desiredNumberScheduled}  ${ds_obj_dictionary.status.numberAvailable}

Verify Deployment Status
    [Documentation]  Verifies that a Deployment exists, and that its status
    ...    is "Available"
    [Arguments]  ${label}  ${dname}
    @{d_obj} =  OpenShiftLibrary.Oc Get  kind=Deployment  label_selector=${label}
    &{d_obj_dictionary} =  Set Variable  ${d_obj}[0]
    Should Match  ${d_obj_dictionary.metadata.name}  ${dname}
    Should Be Equal  ${d_obj_dictionary.status.conditions[0].type}  Available

Verify Operator Status
    [Documentation]  Verifies that an Operator exists, that its status
    ...    is "Succeeded" and that the name matches
    [Arguments]  ${label}  ${operator_name}
    @{op_obj} =  OpenShiftLibrary.Oc Get  kind=ClusterServiceVersion  label_selector=${label}
    &{op_obj_dictionary} =  Set Variable  ${op_obj}[0]
    Should Match  ${op_obj_dictionary.metadata.name}  ${operator_name}
    Should Be Equal  ${op_obj_dictionary.status.phase}  Succeeded

Verify Namespace Status
    [Documentation]  Verifies that a Namespace exists, and that its status
    ...    is "Active"
    [Arguments]  ${label}
    @{ns_obj} =  OpenShiftLibrary.Oc Get  kind=Namespace  label_selector=${label}
    &{ns_obj_dictionary} =  Set Variable  ${ns_obj}[0]
    Should Be Equal  ${ns_obj_dictionary.status.phase}  Active

Verify CR Status
    [Documentation]  Verifies that a CR exists, that it's available
    ...    and that the name matches
    [Arguments]  ${crd}  ${cr_name}  ${status}=Available
    @{cr_obj} =  OpenShiftLibrary.Oc Get  kind=${crd}  name=${cr_name}
    &{cr_obj_dictionary} =  Set Variable  ${cr_obj}[0]
    Should Match  ${cr_obj_dictionary.metadata.name}  ${cr_name}
    Should Be Equal  ${cr_obj_dictionary.status.conditions[0].type}  ${status}
    Should Be Equal  ${cr_obj_dictionary.status.conditions[0].status}  True

Verify Notebook CR Is Running
    [Documentation]  Verifies that a Notebook CR exists, that it's running
    ...    and that the name matches
    [Arguments]  ${cr_name}
    @{cr_obj} =  OpenShiftLibrary.Oc Get  kind=Notebook  name=${cr_name}
    &{cr_obj_dictionary} =  Set Variable  ${cr_obj}[0]
    Should Match  ${cr_obj_dictionary.metadata.name}  ${cr_name}

    # Check if the notebook has ready replicas (indicates it's running)
    ${ready_replicas} =    Set Variable    ${cr_obj_dictionary.status.readyReplicas}
    Should Be Equal    ${ready_replicas}    ${1}    msg=Notebook ${cr_name} is not ready (readyReplicas: ${ready_replicas})

    # Log the current status for debugging
    Log    Notebook ${cr_name} status: readyReplicas=${ready_replicas}

Is RHODS Self-Managed
    [Documentation]     Returns ${FALSE} if RHODS Managed (i.e., Cloud version) is installed
    ...    in the cluster (e.g., usually on OSD, ROSA).
    ...    Returns ${TRUE} if RHODS Self-Managed is installed or if PRODUCT=ODH
    ...
    ...    Note: this keyword is not using OpenShift library to speed up its execution on local.
    ...    You'll find more info at https://github.com/red-hat-data-services/ods-ci/pull/1366
    IF  "${PRODUCT}" == "ODH"  RETURN     ${TRUE}
    ${rc}=    Run And Return Rc    oc get catalogsource addon-managed-odh-catalog -n ${OPERATOR_NAMESPACE}
    Run Keyword And Return    Run Keyword And Return Status      Should Not Be Equal As Numbers    ${rc}    ${0}

Get MachineSets
    [Documentation]    Returns a list of machinesets names
    ${machine_sets_oc} =    Run    oc get machinesets -n openshift-machine-api | awk '{split($0,a); print a[1]}'
    @{machinesets} =    Split To Lines    ${machine_sets_oc}
    ${tmp} =    Remove From List    ${machinesets}    0
    Should Be Equal As Strings    ${tmp}    NAME
    RETURN    @{machinesets}

Fetch Openshift CA Bundle
    [Documentation]    Gets the CA bundle defined in the secret `router-certs-defaults` in namespace `openshift-ingress`
    ...    Useful when working with self-managed clusters to verify connections
    ${rc} =    Run And Return Rc
    ...    oc get secret -n openshift-ingress router-certs-default -o json | jq '.data."tls.crt"' | sed 's/"//g' | base64 -d > openshift_ca.crt  # robocop: disable
    Should Be Equal As Strings    ${rc}    0

Fetch CA Certificate If RHODS Is Self-Managed
    [Documentation]    Fetches the OpenShift CA certificate if the keyword is run in a self-managed environment
    ...    It saves it to a file called `openshift_ca.crt` in the root folder and can be used by other keywords
    ...    e.g. curl commands or Requests calls against unsecured https endpoints.
    ${self_managed} =    Is RHODS Self-Managed
    IF  ${self_managed}==${TRUE}
        Fetch Openshift CA Bundle
    END

Get Events And Pod Logs
    [Documentation]    Fetches the namespace events and the pod logs (all containers).
    ...                It prints and return both items
    [Arguments]    ${namespace}    ${label_selector}
    ${rc}    ${events}=    Run And Return Rc And Output    oc get events -n ${namespace}
    Log    ${events}
    ${rc}    ${podlogs}=    Run And Return Rc And Output
    ...    oc logs -l ${label_selector} --all-containers -n ${namespace} --ignore-errors
    Log    ${podlogs}
    RETURN    ${events}    ${podlogs}

Wait For Pods To Be Ready
    [Documentation]    Waits until the pods with given label selector in the given namespace have `condition=ready`.
    ...                This keyword can also check for the expected number of the pod replicas using `${exp_replicas}`
    ...                argument.
    [Arguments]    ${label_selector}    ${namespace}    ${timeout}=600s    ${exp_replicas}=${NONE}
    ${evaluating_kueue} =  Evaluate  "kueue" in "${label_selector}"
    IF    ${evaluating_kueue}
         Sleep    90s    reason=Waiting for the kueue pods to stabilize
    END
    Wait Until Keyword Succeeds    ${timeout}    5s
    ...    Check If Pod Exists    namespace=${namespace}    label_selector=${label_selector}
    ...    status_only=${FALSE}
    ${rc}    ${out}=    Run And Return Rc And Output
    ...    oc wait --for=condition=ready=true pod -l ${label_selector} -n ${namespace} --timeout=${timeout}
    IF    ${rc} != ${0}
         FAIL     msg=Pod defined by selector "${label_selector}" in "${namespace}" namespace is not ready.
    END
    IF    "${exp_replicas}" != "${NONE}"
        @{replicas}=    Oc Get    kind=Pod    namespace=${namespace}
        ...    label_selector=${label_selector}
        Length Should Be  ${replicas}  ${exp_replicas}
    END

Wait For Deployment Replica To Be Ready
    [Documentation]   Wait for Deployment of ${label_selector} in ${namespace} to have the Replica-Set Ready
    [Arguments]     ${label_selector}    ${namespace}     ${timeout}=1200s    ${exp_replicas}=${NONE}
    Log To Console
    ...    Waiting for Deployment with label "${label_selector}" in Namespace "${namespace}", to have desired Replica-Set ready  #robocop: disable:line-too-long
    IF    "${exp_replicas}" != "${NONE}"
        # Check the expected number of pods replica in Deployment if desired
        Run And Verify Command
        ...    oc get deployment -l ${label_selector} -n ${namespace} -o json | jq -e '.items[].spec | .replicas == ${exp_replicas}'  #robocop: disable:line-too-long
        ...    print_to_log=${FALSE}
    END
    # Wait until pods for the replica are ready
    Wait For Pods To Be Ready    ${label_selector}    ${namespace}    ${timeout}    ${exp_replicas}
    # Now the status should match the number of expected replicas with ready replicas
    Run And Verify Command
    ...    oc get deployment -l ${label_selector} -n ${namespace} -o json | jq -e '.status | .replicas == .readyReplicas'  #robocop: disable:line-too-long
    ...    print_to_log=${FALSE}

Wait For Deployment Replica If Present
    [Documentation]    Wait for a Deployment matching ${label_selector} only if one exists.
    ...    Returns ${TRUE} when a matching Deployment was found and became ready, ${FALSE} if none exist.
    [Arguments]    ${label_selector}    ${namespace}    ${timeout}=400s
    ${rc}    ${name}=    Run And Return Rc And Output
    ...    oc get deployment -l ${label_selector} -n ${namespace} -o jsonpath='{.items[*].metadata.name}'
    # $name is the Python object so oc errors with quotes cannot break the IF.
    # not $name is True for empty stdout; $EMPTY is not defined in RF evaluate.
    IF    $rc != 0 or not $name
        Log To Console    No Deployment with label "${label_selector}" in "${namespace}", skipping wait
        RETURN    ${FALSE}
    END
    Wait For Deployment Replica To Be Ready    namespace=${namespace}
    ...    label_selector=${label_selector}    timeout=${timeout}
    RETURN    ${TRUE}

Get Model Registry Controller Label Selector
    [Documentation]    Return the control-plane selector for the Model Registry controller
    ...    that is actually deployed (AI Hub in 3.6+, catalog overlay, or legacy operator).
    [Arguments]    ${namespace}
    FOR    ${selector}    IN
    ...    control-plane=aihub-controller-manager
    ...    control-plane=catalog-controller-manager
    ...    control-plane=model-registry-operator
        ${rc}    ${name}=    Run And Return Rc And Output
        ...    oc get deployment -l ${selector} -n ${namespace} -o jsonpath='{.items[*].metadata.name}'
        IF    $rc == 0 and $name    RETURN    ${selector}
    END
    Fail    msg=No Model Registry, AI Hub, or catalog controller Deployment was found in ${namespace}

Wait For Pods To Succeed
    [Arguments]    ${label_selector}    ${namespace}    ${timeout}=300s    ${exp_replicas}=${NONE}
    Wait Until Keyword Succeeds    ${timeout}    3s
    ...    Check If Pod Exists    namespace=${namespace}    label_selector=${label_selector}
    ...    status_only=${FALSE}
    ${rc}    ${out}=    Run And Return Rc And Output
    ...    oc wait --for=jsonpath='{.status.phase}'=Succeeded pod -l ${label_selector} -n ${namespace} --timeout=${timeout}
    IF    ${rc} != ${0}
        ${events}    ${podlogs}=    Get Events And Pod Logs    ${namespace}    ${label_selector}
        Fail    msg=Pod did not succeed by timeout
    END
    IF    "${exp_replicas}" != "${NONE}"
        @{replicas}=    Oc Get    kind=Pod    namespace=${namespace}
        ...    label_selector=${label_selector}
        Length Should Be  ${replicas}  ${exp_replicas}
    END

Wait For Pods To Be Terminated
    [Arguments]    ${label_selector}    ${namespace}    ${timeout}=180s
    Wait Until Keyword Succeeds    ${timeout}    3s
    ...    Check If Pod Exists    namespace=${namespace}    label_selector=${label_selector}
    ...    status_only=${FALSE}
    ${rc}    ${out}=    Run And Return Rc And Output
    ...    oc wait --for=delete pod -l ${label_selector} -n ${namespace} --timeout=${timeout}
    Should Be Equal As Numbers    ${rc}    ${0}

Add Secret To Service Account
    [Arguments]    ${sa_name}    ${secret_name}    ${namespace}
    ${rc}    ${out}=    Run And Return Rc And Output
    ...    oc patch sa ${sa_name} -n ${namespace} -p '{"secrets": [{"name": "${secret_name}"}]}'
    Should Be Equal As Integers    ${rc}    ${0}

Get Pod Hardware Resources And Limits
    [Arguments]    ${label_selector}    ${namespace}    ${container_name}=${NONE}
    IF    "${container_name}" == "${NONE}"
        ${rc}    ${resources}=    Run And Return Rc And Output
        ...    oc get pods -l ${label_selector} -n ${namespace} -ojson | jq '.items[].spec.containers[] | .resources'
    ELSE
        ${rc}    ${resources}=    Run And Return Rc And Output
        ...    oc get pods -l ${label_selector} -n ${namespace} -ojson | jq '.items[].spec.containers[] | select(.name=="${container_name}") | .resources'
    END
    Should Be Equal As Integers    ${rc}    ${0}
    ${resources}=    Load Json String    ${resources}
    RETURN    ${resources}

Container Hardware Resources Should Match Expected
    [Documentation]    This keyword checks that the requests/limits set in a specific container in a pod contain the
    ...    requests and limits passed in with `exp_requests` and `exp_limits`. This means that the container might have
    ...    additional requests/limits set which are not explicitly checked against. If you want to make sure you're
    ...    checking all attributes you have to explicitly pass them in with `exp_requests/limits`.
    [Arguments]    ${container_name}    ${pod_label_selector}    ${namespace}
    ...            ${exp_requests}=${NONE}    ${exp_limits}=${NONE}
    ${resources_dict}=    Get Pod Hardware Resources And Limits    label_selector=${pod_label_selector}
    ...    namespace=${namespace}    container_name=${container_name}
    IF    ${exp_requests} == ${NONE}
        Dictionary Should Not Contain Key    ${resources_dict}    requests
    ELSE
        ${requests}=    Set Variable    ${resources_dict}[requests]
        FOR    ${index}    ${resource}    IN ENUMERATE    @{exp_requests.keys()}
            Should Be Equal As Strings    ${requests}[${resource}]    ${exp_requests}[${resource}]
        END
    END
    IF    ${exp_limits} == ${NONE}
        Dictionary Should Not Contain Key    ${resources_dict}    limits
    ELSE
        ${limits}=    Set Variable    ${resources_dict}[limits]
        FOR    ${index}    ${resource}    IN ENUMERATE    @{exp_limits.keys()}
            Should Be Equal As Strings    ${limits}[${resource}]    ${exp_limits}[${resource}]
        END
    END

Wait Until CRD Exists
    [Documentation]    Repeatedly searches for the expected CRD. Stops when it finds it
    [Arguments]    ${crd_fullname}
    Wait Until Keyword Succeeds    15 times    5s
    ...    Oc Get    kind=CustomResourceDefinition    name=${crd_fullname}

Resource Should Exist
    [Documentation]    Check resource exists on a namespace
    [Arguments]       ${resource}     ${resource_name}    ${namespace}
    ${rc}    ${out}=     Run and Return Rc And Output
    ...  oc get ${resource} ${resource_name} -n ${namespace}
    Should Be Equal    "${rc}"    "0"    msg=${out}

Resource Status Should Be
    [Documentation]    Check Resource Status
    [Arguments]       ${oc_get}     ${resource}    ${expected_status}
    ${status}=     Run
    ...  ${oc_get}
    Log    ${status}    console=True
    Should Be Equal    ${status}    ${expected_status}   msg=${resource} is not in ${expected_status} status

Verify Pod Logs Do Not Contain
    [Documentation]    Checks there are no errors on Pod Logs
    [Arguments]    ${pod_name}    ${pod_namespace}    ${regex_pattern}    ${container}
    ${pod_logs}=    Oc Get Pod Logs  name=${pod_name}  namespace=${pod_namespace}  container=${container}
    ${match_list}    Get Regexp Matches   ${pod_logs}     ${regex_pattern}
    ${entry_msg}      Remove Duplicates      ${match_list}
    ${length}         Get Length   ${entry_msg}
    IF   ${length} != ${0}    FAIL    Pod ${pod_name} logs should not contain regexp ${regex_pattern}. Matching log entry: ${entry_msg}
    ...    ELSE    Log    message=Pod ${pod_name} logs does not contain regexp ${regex_pattern}    level=INFO

Is Resource Present
    [Documentation]    Check If Resource Is Present In Namespace
    [Arguments]    ${resource}    ${resource_name}    ${namespace}    ${expected_result}
    ${rc}   ${output}=    Run And Return Rc And Output
    ...    oc get ${resource} ${resource_name} -n ${namespace}
    Should Be Equal    "${rc}"    "${expected_result}"    msg=${resource} does not exist in ${namespace}, ${output}

Create Namespace In Openshift
    [Documentation]    Create a new namespace if it does not already exist.
    ...                Retries briefly: on freshly reinstalled clusters a previous
    ...                namespace of the same name can still be Terminating - a
    ...                Terminating namespace is not treated as present, and the
    ...                create error is surfaced instead of a stale get error (#3276).
    [Arguments]    ${namespace}
    ${rc}   ${phase}=    Run And Return Rc And Output    oc get project ${namespace} -o jsonpath={.status.phase}
    IF    ${rc} == 0 and '${phase}' == 'Active'
        RETURN
    END
    Wait Until Keyword Succeeds    2 min    15 sec
    ...    Create Project And Verify    ${namespace}

Create Project And Verify
    [Documentation]    Create the project and surface the create error (not a
    ...                stale get error). Returns without failing once the namespace
    ...                exists and is Active; a Terminating namespace of the same
    ...                name is not treated as ready.
    [Arguments]    ${namespace}
    ${rc}   ${phase}=    Run And Return Rc And Output    oc get project ${namespace} -o jsonpath={.status.phase}
    IF    ${rc} == 0 and '${phase}' == 'Active'
        RETURN
    END
    ${rc}    ${create_output}=    Run And Return Rc And Output    oc new-project ${namespace}
    Should Be Equal    "${rc}"    "0"    msg=${create_output}

Delete Namespace From Openshift
    [Documentation]    Delete namespace from opneshift if it exists
    [Arguments]    ${namespace}
    ${rc}   ${output}=    Run And Return Rc And Output    oc get project ${namespace}
    IF    ${rc} == 0
        ${rc}   ${output}=    Run And Return Rc And Output    oc delete project ${namespace}
        Should Be Equal    "${rc}"    "0"   msg=${output}
    END

Check If Pod Does Not Exist
    [Documentation]    Check if pod does not exist using pod label-selector
    [Arguments]        ${label_selector}    ${namespace}

    ${rc}   ${output}=    Run And Return Rc And Output
    ...    oc get pod -l {label_selector} -n ${namespace}
    Should Be Equal    "${rc}"    "1"    msg=${output}

Set Default Storage Class In GCP
    [Documentation]    If the storage class exists we can assume we are in GCP. We force ssd-csi to be the default class
    ...    for the duration of this test suite.
    [Arguments]    ${default}
    ${rc}=    Run And Return Rc    oc get storageclass ${default}
    IF    ${rc} == ${0}
        IF    "${default}" == "ssd-csi"
            Run    oc patch storageclass standard-csi -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'  #robocop: disable
            Run    oc patch storageclass ssd-csi -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'  #robocop: disable
        ELSE
            Run    oc patch storageclass ssd-csi -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'  #robocop: disable
            Run    oc patch storageclass standard-csi -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'  #robocop: disable
        END
    ELSE
        Log    Proceeding with default storage class because we're not in GCP
    END

Apply OpenShift Configuration
    [Documentation]    Apply the provided OpenShift configuration using oc apply -f -.
    [Arguments]    ${config}
    ${command}=    Set Variable    oc apply -f ${config}
    ${result}=    Run Process    ${command}    stdin=${config}    shell=True    stdout=PIPE    stderr=PIPE
    Log    ${result.stdout}
    Should Be Equal As Strings    ${result.rc}    0    The oc apply command failed

Set Resource Attribute
    [Documentation]    Sets the value of an attribute of a specific resource
    [Arguments]    ${namespace}    ${resource_type}    ${resource_name}    ${attribute_path}    ${value}
    ${result} =    Run Process    oc patch ${resource_type} ${resource_name} -n ${namespace} --type 'json' -p '[{"op" : "replace" ,"path" : "${attribute_path}" ,"value" : "${value}"}]'
    ...    shell=true    stderr=STDOUT
    IF    $result.rc != 0
        FAIL    Can not set value ${value} to ${resource_type} ${resource_name} attribute ${attribute_path} in the namespace ${namespace}
    END
    Log To Console    ${resource_type} ${resource_name} in the namespace ${namespace} attribute ${attribute_path} value is ${value}

Get Resource Attribute
    [Documentation]    Gets the value of an attribute of a specific resource
    [Arguments]    ${namespace}    ${resource_type}    ${resource_name}    ${attribute_path}
    ${rc}   ${value}=    Run And Return Rc And Output
    ...    oc get ${resource_type}/${resource_name} -n ${namespace} -o 'jsonpath={${attribute_path}}'
    Should Be Equal    "${rc}"    "0"    msg=${value}
    IF    "$value" != "$EMPTY"
        Log To Console    ${resource_type} ${resource_name} in the namespace ${namespace} attribute ${attribute_path} value is ${value}
    ELSE
        Log To Console    ${resource_type} ${resource_name} in the namespace ${namespace} attribute ${attribute_path} value is EMPTY
    END
    RETURN    ${value}

#robocop: disable: line-too-long
Wait Until Csv Is Ready
  [Documentation]   Waits ${timeout} for Operators CSV '${display_name}' to have status phase 'Succeeded'
  [Arguments]    ${display_name}    ${timeout}=10m    ${operators_namespace}=openshift-operators    ${check_interval}=5s
  Log    Waiting ${timeout} for Operator CSV '${display_name}' in ${operators_namespace} to have status phase 'Succeeded'    console=yes
  WHILE   True    limit=${timeout}
  ...    on_limit_message=${timeout} Timeout exceeded waiting for CSV '${display_name}' to be created
    Sleep  ${check_interval}
    ${csv_created}=    Run Process    oc get csv --no-headers -n ${operators_namespace} | awk '/${display_name}/ {print \$1}'    shell=yes
    IF    not $csv_created.stdout    CONTINUE
    Log  The Result of csv_created Output is: ${csv_created.stdout} RC: ${csv_created.rc}    console=yes
    #  In case of upgrade there are 2 operators, we need to wait until only one will be available
    ${lines}=     Split String    ${csv_created.stdout}    \n
    ${line_count}=    Get Length    ${lines}
    IF  ${line_count} > 1    CONTINUE
    ${csv_ready}=    Run Process
    ...    oc wait --timeout\=${timeout} --for jsonpath\='{.status.phase}'\=Succeeded csv -n ${operators_namespace} ${csv_created.stdout}    shell=yes
    Log    The Result of csv_ready Output is: ${csv_ready.stdout} RC: ${csv_ready.rc}    console=yes
    IF    ${csv_ready.rc} == ${0}    BREAK
  END

Search Install Plan
    [Documentation]    Search for an install plan by CSV name and namespace and waits for its information to be available in the sub CR     #robocop:disable
    [Arguments]    ${csv_name}    ${sub_name}    ${namespace}
    ${rc}  ${out}=    Run and Return Rc and Output      oc get installplan -n ${namespace} -ojson | jq '.items[].spec.clusterServiceVersionNames[] | select(. | contains("${csv_name}"))'
    Log    Waiting for Search Install Plan : ${csv_name} in ${namespace}    console=yes
    Should Not Be Empty    ${out}
    ${rc}  ${out}=    Run and Return Rc and Output      oc get subscription ${sub_name} -n ${namespace} -o json | jq '.status.installplan.name'
    Log    Waiting for Install Plan being available in the Subscription CR : ${sub_name} in ${namespace}    console=yes
    Should Not Be Empty    ${out}
    Should Not Be Equal  ${out}  null

Wait For Installplan And Approve It
    [Documentation]    In case of Manual installplan approval, wait for the operator's installplan to appear
    ...    then approve it
    [Arguments]    ${namespace}    ${operator_name}     ${subscription_name}    ${operator_version}=${EMPTY}
    ${csv}=    Evaluate    '${operator_name}.${operator_version}' if '${operator_version}' else '${operator_name}'
    Log    The csv is: ${csv}, operator_version: ${operator_version}, operator_name: ${operator_name}, subscription_name: ${subscription_name}    console=yes    #robocop:disable
    Wait Until Keyword Succeeds    10m    5s    Search Install Plan    ${csv}    ${subscription_name}    ${namespace}
    ${installplan_name}=    Run   oc get subscription ${subscription_name} -n ${namespace} -o json | jq '.status.installplan.name'    #robocop:disable
    IF    "${operator_version}" != "${EMPTY}"
        ${rc}    ${installplan_version_exist}=    Run and Return Rc and Output   oc get installplan ${installplan_name} -n ${namespace} -ojson | jq '.spec.clusterServiceVersionNames[] | select(. == "${csv}")' | tr -d '"'    #robocop:disable
        IF     "${installplan_version_exist}" == "${EMPTY}"
            ${installplans}=    Run   oc get installplan -n ${namespace}
            FAIL    The install plan ${installplan_name} used in sub ${subscription_name} does not match the version: ${operator_version}\nExisting installplans:\n${installplans}    #robocop:disable
        ELSE
            Log    The install plan ${installplan_name} used in sub ${subscription_name} matches the version: ${operator_version}    console=yes    #robocop:disable
        END
    END
    ${installplan_approval}=     Get Resource Attribute      ${namespace}
    ...      InstallPlan       ${installplan_name}        .spec.approval
    Log    The installplan approval for: ${installplan_name} is ${installplan_approval}    console=yes
    IF    "${installplan_approval}" == "Manual"
        Log    Start approving the installplan: ${installplan_name}...    console=yes
        ${patch_status}=    Run And Return Rc    oc patch installplan ${installplan_name} -n ${namespace} -p '{"spec":{"approved": true}}' --type=merge    #robocop:disable
        IF    ${patch_status} == 0
            Log    Approving the installplan ${installplan_name} successfully!!    console=yes
        ELSE
            FAIL    Failed to approving the installplan ${installplan_name}
        END
    END

Approve All Pending Installplans
    [Documentation]    Approves any unapproved installplans in the given namespace.
    ...                Useful for transitive OLM dependencies (e.g. ServiceMesh) that inherit
    ...                Manual approval from a parent subscription.
    [Arguments]    ${namespace}=openshift-operators
    Log    Approving Install Plans in ${namespace}    console=yes
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc get installplan -n ${namespace} -o name 2>/dev/null | xargs -r oc patch -n ${namespace} -p '{"spec":{"approved": true}}' --type=merge
    Log    ${output}    console=yes
    IF    ${rc} != ${0}
        Log    Failed to approve installplans in ${namespace}    console=yes    level=WARN
    END

Set Subscription Install Plan Approval
    [Documentation]    Changes the installPlanApproval mode of a subscription between Manual and Automatic.
    ...                Example: Set Subscription Install Plan Approval    redhat-ods-operator    Manual    rhoai-operator-dev
    [Arguments]    ${namespace}    ${approval_mode}    ${sub_name}
    Log    Setting subscription installPlanApproval to ${approval_mode} in namespace ${namespace}    console=yes
    IF    "${approval_mode}" not in ["Manual", "Automatic"]
        FAIL    Invalid approval_mode: ${approval_mode}. Must be 'Manual' or 'Automatic'.
    END
    Log    Patching subscription ${sub_name} in namespace ${namespace} to set installPlanApproval=${approval_mode}    console=yes
    ${patch_status}=    Run And Return Rc
    ...    oc patch subscription ${sub_name} -n ${namespace} --type merge --patch '{"spec": {"installPlanApproval": "${approval_mode}"}}'
    IF    ${patch_status} == 0
        Log    Successfully set installPlanApproval to ${approval_mode} for subscription ${sub_name}    console=yes
        ${current_approval}=    Get Resource Attribute    ${namespace}    Subscription    ${sub_name}    .spec.installPlanApproval
        Log    Verified: Current installPlanApproval is ${current_approval}    console=yes
        Should Be Equal As Strings    ${current_approval}    ${approval_mode}    msg=InstallPlanApproval verification failed
    ELSE
        FAIL    Failed to set installPlanApproval to ${approval_mode} for subscription ${sub_name} in namespace ${namespace}
    END

Set Subscription Update Channel
    [Documentation]    Changes the update channel of a subscription.
    ...                Waits for old CSV to be deleted and new CSV to become ready after patching.
    ...                Example: Set Subscription Update Channel    redhat-ods-operator    fast-3.x    rhods-operator
    [Arguments]    ${namespace}    ${channel}    ${sub_name}
    Log    Setting subscription update channel to ${channel} in namespace ${namespace}    console=yes
    ${rc}    ${old_csv_name}=    Run And Return Rc And Output
    ...    oc get subscription ${sub_name} -n ${namespace} -o jsonpath='{.status.currentCSV}' 2>/dev/null
    IF    ${rc} == 0 and "${old_csv_name}" != ""
        Log    Current CSV: ${old_csv_name}    console=yes
    ELSE
        Log    No current CSV found for subscription ${sub_name}     console=yes
    END
    ${rc}     ${out}=    Run And Return Rc And Output
    ...    oc patch subscription ${sub_name} -n ${namespace} --type='json' -p='[{"op": "replace", "path": "/spec/channel", "value": "${channel}"}]'
    IF    ${rc} == 0
        Log    Successfully set channel to ${channel} for subscription ${sub_name}    console=yes
        ${current_channel}=    Get Resource Attribute    ${namespace}    Subscription    ${sub_name}    .spec.channel
        Log    Verified: Current channel is ${current_channel}    console=yes
        Should Be Equal As Strings    ${current_channel}    ${channel}    msg=Channel verification failed
        IF    ${rc} == 0 and "${old_csv_name}" != ""
            Log    Waiting for old CSV ${old_csv_name} to be deleted    console=yes
            ${delete_rc}=    Run And Return Rc
            ...    oc wait csv ${old_csv_name} -n ${namespace} --for=delete --timeout=120s
            IF    ${delete_rc} == 0
                Log    Old CSV ${old_csv_name} has been deleted    console=yes
            ELSE
                Log    Old CSV may already be deleted or timeout reached    console=yes    level=WARN
            END
        ELSE
            Log    No old CSV to wait for, continuing    console=yes
        END
        Log    Waiting for new CSV to become ready    console=yes
        ${ready_rc}=    Run And Return Rc
        ...    oc wait csv -n ${namespace} -l operators.coreos.com/${sub_name} --for=jsonpath='{.status.phase}'=Succeeded --timeout=300s
        IF    ${ready_rc} == 0
            Log    New CSV is ready and succeeded    console=yes
        ELSE
            Log    New CSV may not be ready yet or timeout reached    console=yes    level=WARN
        END
    ELSE
        FAIL    Failed to set channel to ${channel} for subscription ${sub_name} in namespace ${namespace}. Reason: ${out}
    END

Set Catalog Source Image
    [Documentation]    Updates the image endpoint of a catalog source.
    ...                Example: Set Catalog Source Image    quay.io/rhoai/rhoai-fbc-fragment:latest    openshift-marketplace    rhoai-catalog-dev
    [Arguments]    ${new_image_url}    ${namespace}=openshift-marketplace    ${cs_name}=rhoai-catalog-dev
    Log    Setting catalog source image to ${new_image_url} in namespace ${namespace}    console=yes
    ${old_image}=    Get Resource Attribute    ${namespace}    CatalogSource    ${cs_name}    .spec.image
    Log    Current catalog source image: ${old_image}    console=yes
    Log    Patching catalog source ${cs_name} in namespace ${namespace} to set image=${new_image_url}    console=yes
    ${patch_status}=    Run And Return Rc
    ...    oc patch catalogsource ${cs_name} -n ${namespace} --type merge --patch '{"spec": {"image": "${new_image_url}"}}'
    IF    ${patch_status} == 0
        Log    Successfully updated catalog source image for ${cs_name}    console=yes
        ${current_image}=    Get Resource Attribute    ${namespace}    CatalogSource    ${cs_name}    .spec.image
        Log    Verified: Current catalog source image is ${current_image}    console=yes
        Should Be Equal As Strings    ${current_image}    ${new_image_url}    msg=Catalog source image verification failed
        Log    Waiting for catalog source pod to restart and become ready    console=yes
        ${rc}=    Run And Return Rc
        ...    oc wait pod -n ${namespace} -l olm.catalogSource=${cs_name} --for=delete --timeout=120s
        IF    ${rc} == 0
            Log    Old catalog source pod deleted    console=yes
        ELSE
            Log    Old catalog source pod may already be deleted or timeout reached    console=yes    level=WARN
        END
        ${rc}=    Run And Return Rc
        ...    oc wait pod -n ${namespace} -l olm.catalogSource=${cs_name} --for=condition=Ready --timeout=300s
        IF    ${rc} == 0
            Log    New catalog source pod is ready    console=yes
        ELSE
            Log    Catalog source pod did not become ready within timeout, but continuing    console=yes    level=WARN
        END
    ELSE
        FAIL    Failed to update catalog source image for ${cs_name} in namespace ${namespace}
    END

Wait For Namespace To Be Active
    [Documentation]    Waits for a given namespace to become active
    [Arguments]    ${namespace}    ${timeout}=30s
    WHILE    True    limit=${timeout}
        ${rc}=    Run And Return Rc    oc get namespace/${namespace}
        IF    "${rc}" == "0"
            BREAK
        END
    END
    ${rc}  ${value}=    Run And Return Rc And Output
    ...    oc wait --for jsonpath='{.status.phase}=Active' --timeout=${timeout} namespace/${namespace}
    Log    ${rc}
    Log    ${value}
    Should Be Equal As Integers    ${rc}    0

Is Cluster Type Managed
    [Documentation]    Find the cluster type based on output of the infrastructure of the cluster
    ...    Returns ${TRUE} if cluster type is Managed
    ...    Returns ${FALSE} if cluster type is Self-Managed
    ${rc}    ${output}=    Run And Return Rc And Output
    ...    oc get infrastructure cluster -o jsonpath='{.status.platformStatus.*.resourceTags[?(@.key=="red-hat-managed")].value}'
    Should Be Equal As Integers    ${rc}    0
    IF    "${output}" == "true"
        RETURN    ${TRUE}
    ELSE
        RETURN    ${FALSE}
    END

Is Disconnected Cluster
    [Documentation]    Find whether the cluster is disconnected (air-gapped) based on the OperatorHub
    ...    "cluster" resource: disconnected clusters have all their default catalog sources disabled
    ...    Returns ${TRUE} if the cluster is disconnected
    ...    Returns ${FALSE} if the cluster is connected
    ...
    ...    Reference implementation: `is_disconnected_cluster` from opendatahub-tests,
    ...    https://github.com/opendatahub-io/opendatahub-tests/blob/main/utilities/infra.py
    ...    Mirrors its behavior so both test suites classify the cluster the same way.
    ${rc}    ${output}=    Run And Return Rc And Output
    ...    oc get operatorhub cluster -o jsonpath='{.spec.disableAllDefaultSources}'
    Should Be Equal As Integers    ${rc}    0
    IF    "${output}" == "true"
        RETURN    ${TRUE}
    ELSE
        RETURN    ${FALSE}
    END

Is Test Enviroment ROSA-HCP
    [Documentation]    Find the test environment based on output of the infrastructure of the cluster
    ...    Returns ${TRUE} if test environment is ROSA_HCP
    ...    Returns ${FALSE} if test environment is not ROSA_HCP
    ${rc}    ${output}=    Run And Return Rc And Output
    ...    oc get infrastructure cluster -o jsonpath='{.metadata.labels.hypershift\\.openshift\\.io/managed}'
    Should Be Equal As Integers    ${rc}    0
    IF    "${output}" == "true"
        RETURN    ${TRUE}
    ELSE
        RETURN    ${FALSE}
    END

Get Access Token
    [Documentation]    Fetch the current users's token
    ${rc}    ${out}=    Run And Return Rc And Output    oc whoami -t
    Should Be Equal As Integers    ${rc}    ${0}    Command 'oc whoami -t' returned non-zero exit code: ${rc}
    RETURN    ${out}

Get Default Storage Class Name
    [Documentation]    Gets the default storage class name from the cluster
    ${rc}    ${sc}=    Run And Return Rc And Output
    ...    oc get storageclass -ojson | jq '.items[].metadata | select(.annotations."storageclass.kubernetes.io/is-default-class"=="true") | .name' | tr -d '"'
    Should Be Equal As Integers    ${rc}    ${0}
    RETURN    ${sc}
