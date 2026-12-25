*** Settings ***
Documentation    Collection of keywords to interact with Workbenches
Library        JupyterLibrary
Resource       ../../../../Page/Components/Components.resource
Resource       ../../../../Common.robot
Resource       ../ODHDataScienceProject/Storages.resource
Resource       Projects.resource


*** Variables ***
${PV_MOUNT_PATH}=    ods-ci-test-path
${WORKBENCH_SECTION_XP}=             xpath=//div[@data-testid="section-workbenches"]
${WORKBENCH_CREATE_BTN_XP}=           xpath=//*[@data-testid="create-workbench-button"]
${WORKBENCH_CREATE_BTN_2_XP}=         xpath=//button[@id="create-button"]
${WORKBENCH_CANCEL_BTN_XP}=         xpath=//button[@id="cancel-button"]
${WORKBENCH_NAME_INPUT_XP}=               xpath=//input[@name="workbench-name"]
${WORKBENCH_DESCR_TXT_XP}=                xpath=//textarea[@name="workbench-description"]
${WORKBENCH_IMAGE_MENU_BTN_XP}=           xpath=//*[@data-testid="workbench-image-stream-selection"]    # robocop: disable
${WORKBENCH_IMAGE_ITEM_BTN_XP}=           xpath=//div[@id="workbench-image-stream-selection"]//li//div
${WORKBENCH_SIZE_MENU_BTN_XP}=           xpath=//section[@id="deployment-size"]//button  # Removing the attribute in case it changes like it did for the image dropdown
${WORKBENCH_SIZE_SIDE_MENU_BTN}=           xpath=//li[@data-testid="deployment-size-jump-link"]//span[text()="Deployment size"]
${WORKBENCH_ACCELERATOR_DROPDOWN_XPATH}=    xpath=//label[@for='modal-notebook-accelerator']/ancestor::div[ contains(@class, '-form__group')]/descendant::button
${WORKBENCH_ACCELERATOR_INPUT_XPATH}=    xpath=//input[@aria-label='Number of accelerators']
${WORKBENCH_ACCELERATOR_LESS_BUTTON_XPATH}=    xpath=${WORKBENCH_ACCELERATOR_INPUT_XPATH}/preceding-sibling::button
${WORKBENCH_ACCELERATOR_PLUS_BUTTON_XPATH}=    xpath=${WORKBENCH_ACCELERATOR_INPUT_XPATH}/following-sibling::button
${WORKBENCH_SIZE_ITEM_BTN_XP}=           xpath=//*[@data-testid="container-size-group"]//button
${WORKBENCH_GPU_MENU_BTN_XP}=           xpath=//section[@id="deployment-size"]//button[contains(@aria-labelledby,"gpu-numbers")]     # robocop: disable
${WORKBENCH_GPU_ITEM_BTN_XP}=           xpath=//ul[@data-id="gpu-select"]/li/button
${WORKBENCH_ADD_VAR_BTN_XP}=           xpath=//button[@data-testid="add-variable-button"]
${WORKBENCH_USE_CONNECTION_CHK_XP}=           xpath=//input[@name="enable-data-connection-checkbox"]
${WORKBENCH_EXISTING_CONNECTION_RAD_XP}=      xpath=//button[@data-testid="attach-existing-connection-button"]
${WORKBENCH_STATUS_STOPPED}=                  Stopped
${WORKBENCH_STATUS_RUNNING}=                  Ready
${WORKBENCH_STATUS_STARTING}=                 Starting
${WORKBENCH_STATUS_FAILED}=                   Failed
${WORKBENCH_IMAGE_VER_LABEL}=        //label[@for="workbench-image-version-selection"]
${WORKBENCH_IMAGE_VER_BUTTON}=       //button[@data-testid="workbench-image-version-selection"]
${WORKBENCH_IMAGE_VER_DROPDOWN}=     //*[@id="workbench-image-version-selection"]
# Standard Data Science https://github.com/red-hat-data-services/notebooks/blob/main/manifests/base/jupyter-datascience-notebook-imagestream.yaml
# vs
# Jupyter Data Science https://github.com/opendatahub-io/notebooks/blob/main/manifests/base/jupyter-datascience-notebook-imagestream.yaml
&{IMAGE_ID_MAPPING}=                 Jupyter | Minimal | CPU | Python 3.12=minimal-notebook
...                                  Jupyter | Minimal | CUDA | Python 3.12=minimal-gpu
...                                  Jupyter | PyTorch | CUDA | Python 3.12=pytorch
...                                  Jupyter | Data Science | CPU | Python 3.12=data-science-notebook
...                                  Jupyter | Data Science | CPU | Python 3.12=datascience-notebook
...                                  Jupyter | TensorFlow | CUDA | Python 3.12=tensorflow
${KEYVALUE_TYPE}=        Key / value
${UPLOAD_TYPE}=        Upload
${ENV_VARIABLES_SECTION_XP}=        xpath=//section[@aria-label="Environment variables"]
${ENV_DATA_CONNECTION_SECTION_XP}=   xpath=//section[@aria-label="Connections"]
${DC_WORKBENCH_SELECTOR}=       xpath=//*[@id="select-connection"]
${ERROR_ICON_XP}=        span[contains(@class,'pf-m-danger')]


*** Keywords ***
Create Workbench
    [Documentation]     Creates a new workbench in a Data Science project. It assumes
    ...                 the DS Project data. It allows to add new or existent PV storage,
    ...                 add Environment variables and select Jupyter image
    [Arguments]     ${workbench_title}  ${workbench_description}  ${prj_title}   ${image_name}   ${hardware_profile}
    ...             ${storage}  ${pv_existent}   ${pv_name}  ${pv_description}  ${pv_size}    ${gpus}=${NONE}
    ...             ${press_cancel}=${FALSE}  ${version}=default  ${envs}=${NONE}
    ...             ${data_connection}=${NONE}
    Open Data Science Project Details Page       project_title=${prj_title}    tab_id=workbenches
    Wait Until Element Is Enabled    ${WORKBENCH_CREATE_BTN_XP}
    # Retry: the project details page can re-render between finding the button and clicking it
    Retry To Click Element    ${WORKBENCH_CREATE_BTN_XP}
    Wait Until Page Contains Element    ${WORKBENCH_NAME_INPUT_XP}
    Run Keyword And Continue On Failure     Element Should Be Disabled    ${WORKBENCH_CREATE_BTN_2_XP}
    Input Text    ${WORKBENCH_NAME_INPUT_XP}    ${workbench_title}
    Input Text    ${WORKBENCH_DESCR_TXT_XP}    ${workbench_description}
    Run Keyword And Continue On Failure     Element Should Be Disabled    ${WORKBENCH_CREATE_BTN_2_XP}
    Select Workbench Image    image_name=${image_name}    version=${version}
    IF    "${hardware_profile}" != "${NONE}"    Select Workbench Container Size    hardware_profile=${hardware_profile}
    IF    "${gpus}" != "${NONE}"    Select Workbench Number Of GPUs    gpus=${gpus}
    IF    "${envs}" != "${NONE}"
        ${envs_copy}=    Copy List    ${envs}    deepcopy=${TRUE}
        Add Environment Variables In Workbench    env_variables=${envs_copy}
    END
    IF    "${data_connection}" != "${NONE}"
        Add Existing Data Connection In Workbench    data_connection=${data_connection}
    END
    IF    "${storage}" == "Persistent"
        IF    ${pv_existent} == ${TRUE}
            # Use the `Jump to section` links in the page to scroll the section into view
            Click Element    //a[@href="#cluster-storage"]
            Click Element    //*[@data-testid="existing-storage-button"]
            Select An Existent PV   ${pv_name}   ${PV_MOUNT_PATH}
        ELSE IF   ${pv_existent} == ${FALSE}
            Log    msg=Delete PVC '${pv_name}' before creating new one via the Workbench dialog
            Delete PVC In Project From CLI    pvc_title=${pv_name}    project_title=${prj_title}
            # Use the `Jump to section` links in the page to scroll the section into view
            Click Element    //a[@href="#cluster-storage"]
            Click Element   //*[@data-testid="create-storage-button"]
            Fill In New PV Data    name=${pv_name}    size=${pv_size}    description=${pv_description}
            Click Button    ${STORAGE_SUBMIT_BTN_XP}
        ELSE
            Log    msg="pv_existent" argument not set, using default PV settings   level=WARN
            Delete PVC In Project From CLI    pvc_title=${workbench_title}    project_title=${prj_title}
        END
    ELSE
        Click Element   xpath=//input[@name="ephemeral-storage-type-radio"]
    END
    IF    ${press_cancel} == ${TRUE}
        Click Button    ${GENERIC_CANCEL_BTN_XP}
    ELSE
        Wait Until Element Is Enabled    ${WORKBENCH_CREATE_BTN_2_XP}
        Click Button    ${WORKBENCH_CREATE_BTN_2_XP}
    END
    Wait Until Element Is Not Visible    //form    10s
    Open Data Science Project Details Page       project_title=${prj_title}    tab_id=workbenches

#robocop: disable: line-too-long
Add Environment Variables In Workbench
    [Documentation]    Adds the environment variables through the workbench creation page
    [Arguments]    ${env_variables}
    # Use the `Jump to section` links in the page to scroll the section into view
    Click Element    //a[@href="#environment-variables"]
    Click Element    ${WORKBENCH_ADD_VAR_BTN_XP}
    ${n_objects}=    Get Length    ${env_variables}
    FOR    ${idx}   ${env_variable}    IN ENUMERATE    @{env_variables}    start=1
        ${k8s__type}=    Set Variable    ${env_variable}[k8s_type]
        ${input_type}=    Set Variable    ${env_variable}[input_type]
        Remove From Dictionary    ${env_variable}     k8s_type    input_type
        Select Environment Variable Types    k8s_type=${k8s__type}    input_type=${input_type}    variable_index=${idx}
        IF    "${input_type}" == "${KEYVALUE_TYPE}"
            ${n_pairs}=    Get Length    ${env_variable.keys()}
            FOR  ${pair_idx}   ${key}  ${value}  IN ENUMERATE  &{env_variable}
                Log   ${pair_idx}-${key}-${value}
                Run Keyword And Continue On Failure    Wait Until Page Contains Element
                ...    xpath=//input[@aria-label="key of item ${pair_idx}"]
                Input Text    ${ENV_VARIABLES_SECTION_XP}/div[contains(@class, "-l-split")][${idx}]//input[@aria-label="key of item ${pair_idx}"]
                ...           ${key}
                Input Text    ${ENV_VARIABLES_SECTION_XP}/div[contains(@class, "-l-split")][${idx}]//input[@aria-label="value of item ${pair_idx}"]
                ...           ${value}
                IF    ${n_pairs}-${pair_idx} > 1
                    ${another_key_button_xpath}=    Set Variable
                    ...    //section[@aria-label="Environment variables"]/div[contains(@class, "-l-split")][${idx}]//button[@data-testid="another-key-value-pair-button"]  # robocop: disable:line-too-long
                    # Assure that the button we want to click is in the view
                    Execute Javascript
                    ...    document.evaluate('${another_key_button_xpath}', document, null, XPathResult.FIRST_ORDERED_NODE_TYPE, null).singleNodeValue.scrollIntoView()  # robocop: disable:line-too-long
                    Click Element    xpath=${another_key_button_xpath}
                END
            END
        ELSE IF  "${input_type}" == "${UPLOAD_TYPE}"
            ${rc}    ${pwd}=    Run And Return Rc And Output    echo $PWD
            Choose File    ${ENV_VARIABLES_SECTION_XP}/div[(contains(@class, "-l-split"))][${idx}]//div[(contains(@class, "-c-file-upload"))]//input[@type="file"]    ${pwd}/${env_variable}[filepath]  # robocop: disable:line-too-long
        END
        IF    ${n_objects}-${idx} > 0
            Click Button    Add more variables
        END
    END

Add Existing Data Connection In Workbench
    [Documentation]    Adds the data connection through the workbench creation page
    [Arguments]    ${data_connection}
    # Use the `Jump to section` links in the page to scroll the section into view
    Click Element    ${ENV_DATA_CONNECTION_SECTION_XP}
    Click Element    ${WORKBENCH_EXISTING_CONNECTION_RAD_XP}
    Run Keyword And Ignore Error    Click Element    //button[@aria-label="Connections"]
    Click Element    xpath=//*[.="${data_connection}"]
    Run Keyword And Ignore Error    Click Element    //button[@aria-label="Connections"]
    Click Element    xpath=//button[@data-testid="attach-button"]

Select Environment Variable Types
    [Documentation]    Selects the type of environment variable in the workbench creation page: Secret vs Config Map
    [Arguments]    ${k8s_type}    ${input_type}    ${variable_index}
    Run Keyword And Continue On Failure    Wait Until Page Contains Element
    ...    ${ENV_VARIABLES_SECTION_XP}/div[contains(@class, "-l-split")][${variable_index}]//button[@aria-label="Options menu"]
    Click Element    ${ENV_VARIABLES_SECTION_XP}/div[contains(@class, "-l-split")][${variable_index}]//button[@aria-label="Options menu"]
    Wait Until Page Contains Element    xpath=//ul[@role="listbox"]/li/button[contains(.,"${k8s_type}")]
    Click Element    xpath=//ul[@role="listbox"]/li/button[contains(.,"${k8s_type}")]
    Run Keyword And Continue On Failure
    ...    Wait Until Page Contains Element    ${ENV_VARIABLES_SECTION_XP}//button[contains(.,"Select one")]
    Click Element    ${ENV_VARIABLES_SECTION_XP}/div[contains(@class, "-l-split")][${variable_index}]//button[contains(.,"Select one")]
    Wait Until Page Contains Element    xpath=//ul[@role="listbox"]/li/button[contains(.,"${input_type}")]
    Click Element    xpath=//ul[@role="listbox"]/li/button[contains(.,"${input_type}")]

Remove All Environment Variables
    [Documentation]    Removes all the added environment variables from the workbench creation page
    ${remove_buttons}=    Get WebElements    xpath=//section[@id="environment-variable"]//button
    FOR    ${rb}    IN    @{remove_buttons}
        Click Element    ${rb}
    END

Select An Existent PV
    [Documentation]    Selects an existent PV Storage in the workbench creation page
    [Arguments]    ${name}  ${path}
    Wait Until Page Contains Element    //*[@data-testid="mount-path-folder-value"]
    Input Text    //*[@data-testid="mount-path-folder-value"]    ${path}
    Click Element    //*[@data-testid="modal-submit-button"]

Select Workbench Image
    [Documentation]    Selects a Jupyter image in the workbench creation page
    [Arguments]     ${image_name}    ${version}=default
    Click Element    //a[@href="#name-and-description"]
    # ImageStreams are fetched asynchronously; the dashboard renders a Skeleton until they
    # load, so workbench-image-stream-selection is not in the DOM yet (default wait is 5s).
    Wait Until Page Contains Element    ${WORKBENCH_IMAGE_MENU_BTN_XP}    timeout=15s
    Wait Until Element Is Enabled    ${WORKBENCH_IMAGE_MENU_BTN_XP}    timeout=10s
    Click Element    ${WORKBENCH_IMAGE_MENU_BTN_XP}
    Wait Until Page Contains Element    ${WORKBENCH_IMAGE_ITEM_BTN_XP}\[text()="${image_name}"]    timeout=10s
    Click Element    ${WORKBENCH_IMAGE_ITEM_BTN_XP}\[text()="${image_name}"]
    IF    "${version}" != "${NONE}"
        IF    "${version}"=="default"
            Verify Version Selection Dropdown
        ELSE IF    "${version}"=="previous"
            Select Workbench Image Version    ${version}
        ELSE
            Fail    ${version} does not exist, use default/previous
        END
    END
    # For Jupyter 4, we need to update global default variable values (images 2024b and newer)
    # This calls method from JupyterLibrary Version.resource module
    # https://github.com/robots-from-jupyter/robotframework-jupyterlibrary/blob/9e25fcb89a5f1a723c59e9b96706e4c638e0d9be/src/JupyterLibrary/clients/jupyterlab/Version.resource
    Update Globals For JupyterLab 4

Verify Version Selection Dropdown
    [Documentation]    Verifies the version selection dropdown is present
    ...                uses the latest image by default, and has two options
    Wait Until Page Contains Element    xpath=${WORKBENCH_IMAGE_VER_LABEL}
    Wait Until Page Contains Element    xpath=${WORKBENCH_IMAGE_VER_BUTTON}
    Click Element    xpath=${WORKBENCH_IMAGE_VER_BUTTON}
    Wait Until Page Contains Element    xpath=${WORKBENCH_IMAGE_VER_DROPDOWN}

    # Check that the default value of the image version is truly the default one
    Page Should Contain Element    xpath=${WORKBENCH_IMAGE_VER_BUTTON}//*[contains(text(), "${DEFAULT_NOTEBOOK_VER}")]

    ${default_ntb_version_selection_xpath}=    Set Variable    ${WORKBENCH_IMAGE_VER_DROPDOWN}//span//div[contains(text(), "${DEFAULT_NOTEBOOK_VER}")]

    # Check that there is the default ntb image version present in the selection
    Page Should Contain Element    xpath=${default_ntb_version_selection_xpath}
    # Check that there is the previous ntb image version present in the selection
    Page Should Contain Element    xpath=${WORKBENCH_IMAGE_VER_DROPDOWN}//span//div[contains(text(), "${PREVIOUS_NOTEBOOK_VER}")]
    # Check that we have the "Latest" label present in the selection
    Page Should Contain Element    xpath=${WORKBENCH_IMAGE_VER_DROPDOWN}//*[@data-testid="notebook-image-availability"]//*[contains(text(),"Latest")]
    # Check that the "Latest" label is assigned to the expected default ntb image version in the selection
    Page Should Contain Element    xpath=${default_ntb_version_selection_xpath}/..//*[@data-testid="notebook-image-availability"]//*[contains(text(),"Latest")]

    Click Element    xpath=${WORKBENCH_IMAGE_VER_BUTTON}

Select Workbench Image Version
    [Documentation]    Select the (default | previous) image version
    [Arguments]    ${version}=default
    Verify Version Selection Dropdown
    Click Element    xpath=${WORKBENCH_IMAGE_VER_BUTTON}
    Wait Until Page Contains Element    xpath=${WORKBENCH_IMAGE_VER_DROPDOWN}
    IF    "${version}"=="default"
        Click Element    xpath=${WORKBENCH_IMAGE_VER_DROPDOWN}//span//div[contains(text(), "${DEFAULT_NOTEBOOK_VER}")]/../../..
    ELSE IF    "${version}"=="previous"
        Click Element    xpath=${WORKBENCH_IMAGE_VER_DROPDOWN}//span//div[contains(text(), "${PREVIOUS_NOTEBOOK_VER}")]/../../..
    ELSE
        Fail    ${version} does not exist, use default/previous
    END

Select Workbench Container Size
    [Documentation]    Selects the container size in the workbench creation page
    [Arguments]     ${hardware_profile}=default-profile
    Wait Until Page Contains Element    ${WORKBENCH_SIZE_SIDE_MENU_BTN}
    Click Element    ${WORKBENCH_SIZE_SIDE_MENU_BTN}
    Select Hardware Profile    ${hardware_profile}

Workbench Should Be Listed
    [Documentation]    Checks a workbench is listed in the DS Project details page
    [Arguments]     ${workbench_title}    ${timeout}=10s
    Run keyword And Continue On Failure
    ...    Wait Until Page Contains Element
    ...    ${WORKBENCH_SECTION_XP}//td[@data-label="Name"]//*[.="${workbench_title}"]    timeout=${timeout}

Workbench With Description Should Be Listed
    [Documentation]    Checks a workbench with particular name and description is listed in the DS Project details page
    [Arguments]     ${workbench_title}  ${workbench_description}    ${timeout}=10s
    Run keyword And Continue On Failure
    ...    Wait Until Page Contains Element
    ...    ${WORKBENCH_SECTION_XP}//td[@data-label="Name"][//*[text()="${workbench_title}"] and //p[text()="${workbench_description}"]]
    ...    timeout=${timeout}

Workbench Should Not Be Listed
    [Documentation]    Checks a workbench is not listed in the DS Project details page
    [Arguments]     ${workbench_title}
    Run keyword And Continue On Failure
    ...    Wait Until Page Does Not Contain Element
    ...        ${WORKBENCH_SECTION_XP}//td[@data-label="Name"]/*[div[text()="${workbench_title}"]]

Workbench Status Should Be
    [Documentation]    Checks a workbench status is the expected one in the DS Project details page
    [Arguments]     ${workbench_title}      ${status}    ${timeout}=10
    Run keyword And Continue On Failure
    ...    Wait Until Page Contains Element
    ...    ${WORKBENCH_SECTION_XP}//td[@data-label="Name"]//*[.="${workbench_title}"]/../../../td[@data-label="Status"]//span[text()="${status}"]
    ...    timeout=${timeout}

Status Error Icon Should Appear
    [Documentation]    Checks if the error icon appears on the given workbench
    [Arguments]     ${workbench_title}
    Page Should Contain Element
    ...        ${WORKBENCH_SECTION_XP}//tr[td[@data-label="Name"]/*[div[text()="${workbench_title}"]]]/td[@data-label="Status"]//p//${ERROR_ICON_XP}    # robocop: disable
    Mouse Over    ${WORKBENCH_SECTION_XP}//tr[td[@data-label="Name"]/*[div[text()="${workbench_title}"]]]/td[@data-label="Status"]//p//${ERROR_ICON_XP}    # robocop: disable
    Wait Until Page Contains    Insufficient resources to start

Wait Until Workbench Is Started
    [Documentation]    Waits until workbench status is "Ready" in the DS Project details page.
    ...                When ${namespace} is provided, races the Ready check against a terminal pod
    ...                failure (ImagePullBackOff / CrashLoopBackOff) so the test fails fast with
    ...                the pod reason instead of waiting out the whole budget: a pod stuck on an
    ...                unpullable image never becomes Ready and must not consume the full timeout
    ...                (ods-ci #3282/#3283). ErrImagePull is deliberately not terminal: the first
    ...                pull failure may be transient and recover within kubelet backoff.
    [Arguments]     ${workbench_title}      ${timeout}=40s    ${namespace}=${EMPTY}
    IF    "${namespace}" == "${EMPTY}"
        Wait Until Keyword Succeeds    ${timeout}    5s    Workbench Status Should Be
        ...    workbench_title=${workbench_title}    status=${WORKBENCH_STATUS_RUNNING}
        RETURN
    END
    WHILE    True    limit=${timeout}    on_limit=pass
        ${ready}=    Run Keyword And Return Status    Page Should Contain Element
        ...    ${WORKBENCH_SECTION_XP}//td[@data-label="Name"]//*[."${workbench_title}"]/../../../td[@data-label="Status"]//span[text()="${WORKBENCH_STATUS_RUNNING}"]
        IF    ${ready}    BREAK
        ${reason}=    Workbench Pod Terminal Failure Reason    ${workbench_title}    ${namespace}
        IF    '${reason}' != 'NONE'
            Fail    msg=Workbench ''${workbench_title}'' failed to start: pod terminal failure (${reason}); see ods-ci #3282/#3283 for the known image-access defects
        END
        Sleep    10s
    END
    ${now_ready}=    Run Keyword And Return Status    Page Should Contain Element
    ...    ${WORKBENCH_SECTION_XP}//td[@data-label="Name"]//*[".${workbench_title}"]/../../../td[@data-label="Status"]//span[text()="${WORKBENCH_STATUS_RUNNING}"]
    IF    not ${now_ready}
        Log Workbench Start Diagnostics    ${workbench_title}    ${namespace}
        Fail    msg=Timed out after ${timeout} waiting for workbench '${workbench_title}' to become Ready (diagnostics logged; no terminal pod failure detected)
    END

Log Workbench Start Diagnostics
    [Documentation]    Captures why a workbench never reached Ready: pod phase/ready/restarts,
    ...                the Notebook CR conditions, and the namespace routes. Logged when the
    ...                Ready wait times out so the robot output carries the post-mortem
    ...                without cluster access (ods-ci #3275 follow-up).
    [Arguments]    ${workbench_title}    ${namespace}
    ${rc}    ${cr_name}=    Get Openshift Notebook CR From Workbench
    ...    workbench_title=${workbench_title}    namespace=${namespace}
    Log    console=yes    msg=Workbench start diagnostics for '${workbench_title}' in ${namespace} (CR: ${cr_name}, lookup rc=${rc})
    IF    '${cr_name}' == ''
        RETURN
    END
    ${pod}=    Run Process
    ...    oc get pod ${cr_name}-0 -n ${namespace} -o jsonpath\='{.status.phase} ready={.status.containerStatuses[*].ready} restarts={.status.containerStatuses[*].restartCount}'
    ...    shell=yes    timeout=30s
    Log    console=yes    msg=Pod phase/ready/restarts: ${pod.stdout}
    ${cr}=    Run Process
    ...    oc get notebook ${cr_name} -n ${namespace} -o jsonpath\='{.status.conditions}'
    ...    shell=yes    timeout=30s
    Log    console=yes    msg=Notebook CR conditions: ${cr.stdout}
    ${routes}=    Run Process    oc get route -n ${namespace} -o wide    shell=yes    timeout=30s
    Log    console=yes    msg=Routes in namespace:
    Log    console=yes    msg=${routes.stdout}

Workbench Pod Terminal Failure Reason
    [Documentation]    Returns the waiting reason of the workbench pod when it is terminal
    ...                (ImagePullBackOff or CrashLoopBackOff), else NONE. The Notebook CR may
    ...                not exist yet in the first seconds after start - that is a normal
    ...                Starting state, not a failure.
    [Arguments]    ${workbench_title}    ${namespace}
    ${rc}    ${cr_name}=    Get Openshift Notebook CR From Workbench
    ...    workbench_title=${workbench_title}    namespace=${namespace}
    IF    ${rc} != 0 or '${cr_name}' == ''
        RETURN    NONE
    END
    ${result}=    Run Process
    ...    oc get pod ${cr_name}-0 -n ${namespace} -o jsonpath\='{.status.containerStatuses[*].state.waiting.reason}'
    ...    shell=yes    timeout=30s
    IF    ${result.rc} != 0
        RETURN    NONE
    END
    ${reasons}=    Set Variable    ${result.stdout}
    IF    'ImagePullBackOff' in """${reasons}""" or 'CrashLoopBackOff' in """${reasons}"""
        RETURN    ${reasons}
    END
    RETURN    NONE

Wait Until Workbench Is Stopped
    [Documentation]    Waits until workbench status is "STOPPED" in the DS Project details page
    [Arguments]     ${workbench_title}      ${timeout}=40s
    Wait Until Keyword Succeeds    ${timeout}    5s      Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_STOPPED}

Wait Until Workbench Is Restarting
    [Documentation]    Waits until workbench status is "STARTING" in the DS Project details page
    [Arguments]     ${workbench_title}      ${timeout}=40s
    Wait Until Keyword Succeeds    ${timeout}    5s      Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_STARTING}

Wait Until Workbench Is Failed
    [Documentation]    Waits until workbench status is "FAIL" in the DS Project details page
    [Arguments]     ${workbench_title}      ${timeout}=40s
    Wait Until Keyword Succeeds    ${timeout}    5s      Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_FAILED}

Start Workbench
    [Documentation]    Starts a workbench from the DS Project details page.
    ...                When ${project_title} is given, the Ready wait races a terminal
    ...                pod failure and fails fast instead of waiting out the budget.
    [Arguments]     ${workbench_title}      ${timeout}=60s    ${project_title}=${NONE}
    ${namespace}=    Set Variable    ${EMPTY}
    IF    "${project_title}" != "${NONE}"
        ${namespace}=    Get Openshift Namespace From Data Science Project    project_title=${project_title}
    END
    ${is_stopped}=      Run Keyword And Return Status   Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_STOPPED}
    IF    ${is_stopped} == ${TRUE}
        Click Button    xpath=//div[@data-testid="table-row-title"]//*[text()="${workbench_title}"]/ancestor::tr//button[@data-testid="notebook-start-action"]
    ELSE
        Log     msg=Cannot start ${workbench_title} workbench because it is not stopped.
    END
    Wait Until Workbench Is Started     workbench_title=${workbench_title}   timeout=${timeout}    namespace=${namespace}

Access To Workbench
    [Documentation]    Gets access to a workbench from DS Project details page after it got launched
    [Arguments]    ${username}  ${password}  ${auth_type}    ${expected_ide}=JupyterLab
    Run Keyword And Warn On Failure    Wait Until Page Contains    Log in with OpenShift    timeout=15s
    ${oauth_prompt_visible} =    Is OpenShift OAuth Login Prompt Visible
    IF  ${oauth_prompt_visible}    Click Button     Log in with OpenShift
    Run Keyword And Warn On Failure   Login To Openshift  ${username}  ${password}  ${auth_type}
    Verify Service Account Authorization Not Required
    IF  "${expected_ide}"=="VSCode"
        Wait Until Page Contains Element  xpath://div[@class="menubar-menu-button"]  timeout=60s
        Wait Until Page Contains Element  xpath://div[@class="monaco-dialog-box"]  timeout=60s
        Wait Until Page Contains  Do you trust the authors of the files in this folder?
    ELSE IF  "${expected_ide}"=="JupyterLab"
        Wait Until Page Contains Element  xpath://div[@id="jp-top-panel"]  timeout=90s
        Maybe Close Popup
    ELSE
        Fail    msg=Unknown IDE typy given: '${expected_ide}'. Please check and fix or implement.
    END

Launch And Access Workbench
    [Documentation]    Launches a workbench from DS Project details page and returns the handle of the current tab
    [Arguments]     ${workbench_title}    ${username}=${TEST_USER_3.USERNAME}
    ...    ${password}=${TEST_USER_3.PASSWORD}  ${auth_type}=${TEST_USER_3.AUTH_TYPE}
    ${is_started}=      Run Keyword And Return Status   Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_RUNNING}
    IF    ${is_started} == ${TRUE}
        ${previous_handle}=    Open Workbench    workbench_title=${workbench_title}
        Access To Workbench    username=${username}    password=${password}
        ...    auth_type=${auth_type}
    ELSE
        Fail   msg=Cannot Launch And Access Workbench ${workbench_title} because it is not running...
    END
    RETURN    ${previous_handle}

Open Workbench
    [Documentation]    Clicks on "open" link for a given workbench and returns the handle of the current tab
    [Arguments]    ${workbench_title}
    ${open_workbench_link}=    Set Variable    //*[@data-testid="notebook-route-link" and .//*[text()="${workbench_title}"]]
    SeleniumLibrary.Wait Until Page Contains Element    ${open_workbench_link}    timeout=30s
    SeleniumLibrary.Click Link    ${open_workbench_link}
    ${previous_handle}=    SeleniumLibrary.Switch Window    NEW

    # Wait and retry if workbench is not ready yet
    Wait Until Keyword Succeeds    2 min    5s    Verify Workbench Is Available

    RETURN    ${previous_handle}

Verify Workbench Is Available
    [Documentation]    Verifies that the workbench is available and ready to use.
    ...                If "Application is not available" is detected, reload the page to retry.
    ${app_not_available}=    Run Keyword And Return Status
    ...    SeleniumLibrary.Page Should Contain    Application is not available
    IF    ${app_not_available}
        Log    msg=Application is not available, reloading page to retry...    level=INFO
        SeleniumLibrary.Reload Page
        # Give the page a moment to load after reload
        Sleep    2s
        Fail    msg=Application is not available - page reloaded for retry
    END
    # If we reach here, the application is available
    Log    msg=Workbench application is available and ready    level=INFO

Does Workbench Have A Description
    [Documentation]    Checks if a Workbench has a description in the list view of the project
    [Arguments]    ${workbench_title}
    ${has_description}=    Run Keyword And Return Status    SeleniumLibrary.Page Should Contain Element
    ...    ${WORKBENCH_SECTION_XP}//td[@data-label="Name"]//*[.="${workbench_title}"]/../span[@data-testid="table-row-title-description"]    # robocop: disable
    RETURN    ${has_description}

Stop Workbench
    [Documentation]    Stops a workbench from DS Project details page
    [Arguments]     ${workbench_title}    ${press_cancel}=${FALSE}    ${from_running}=${TRUE}
    ${is_started}=      Run Keyword And Return Status   Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_RUNNING}
    ${is_starting}=      Run Keyword And Return Status   Workbench Status Should Be
    ...    workbench_title=${workbench_title}   status=${WORKBENCH_STATUS_STARTING}
    IF    ${is_started} == ${TRUE} or ${is_starting} == ${TRUE}
        Click Button    xpath=//div[@data-testid="table-row-title"]//*[text()="${workbench_title}"]/ancestor::tr//button[@data-testid="state-action-toggle"]
        Wait Until Generic Modal Appears
        Handle Stop Workbench Confirmation Modal    workbench_title=${workbench_title}
        ...    press_cancel=${press_cancel}
        ...    from_running=${from_running}
    ELSE
        Fail   msg=Cannot stop workbench ${workbench_title} because it is not neither running or starting...
    END

Handle Stop Workbench Confirmation Modal
    [Documentation]    Handles modal to stop workbench
    [Arguments]    ${workbench_title}    ${press_cancel}=${FALSE}    ${from_running}=${TRUE}
    Run Keyword And Continue On Failure    Page Should Contain    Stop workbench?
    IF    ${from_running} == ${TRUE}
        Run Keyword And Continue On Failure
        ...    Page Should Contain    Any unsaved changes to the ${workbench_title} will be lost.
        Run Keyword And Continue On Failure
        ...    Page Should Contain    To save changes, open the workbench.
        Run Keyword And Continue On Failure
        ...    Page Should Contain Element    xpath=//a[.="open the workbench"]
    END
    Run Keyword And Continue On Failure    Page Should Contain Element    xpath=//input[@id="dont-show-again"]
    Run Keyword And Continue On Failure    Click Element    xpath=//input[@id="dont-show-again"]
    Run Keyword And Continue On Failure    Click Element    xpath=//input[@id="dont-show-again"]
    IF    ${press_cancel} == ${TRUE}
        Click Button    ${GENERIC_CANCEL_BTN_XP}
    ELSE
        Click Button    ${GENERIC_STOP_BTN_XP}
    END

Delete Workbench
    [Documentation]    Deletes a workbench
    [Arguments]     ${workbench_title}    ${press_cancel}=${FALSE}
    ODHDashboard.Click Action From Actions Menu    item_title=${workbench_title}    item_type=workbench    action=Delete
    Handle Deletion Confirmation Modal    item_title=${workbench_title}    item_type=workbench    press_cancel=${press_cancel}

Edit Workbench
    [Documentation]    Edits a workbench
    [Arguments]     ${workbench_title}
    ODHDashboard.Click Action From Actions Menu    item_title=${workbench_title}    item_type=workbench    action=Edit
    Wait Until Page Contains Element    ${WORKBENCH_NAME_INPUT_XP}
    # Also wait until the workbench name is populated in the text field - let's wait for DOM to finish
    Wait For Condition    return document.readyState == "complete"    timeout=5s

Verify Workbench Image In Jupyter Lab
    [Documentation]    Checks if the launched workbench is the expected one
    [Arguments]     ${workbench_title}    ${image}    ${project_title}
    ${namespace}=    Get Openshift Namespace From Data Science Project   project_title=${project_title}
    ${_}  ${cr_name}=    Get Openshift Notebook CR From Workbench    workbench_title=${workbench_title}  namespace=${namespace}
    ${current_url}=     Get Location
    Location Should Contain    ${cr_name}
    Location Should Contain    ${namespace}
    Open New Notebook In Jupyterlab Menu
    Spawned Image Check    ${IMAGE_ID_MAPPING}[${image}]

Get Openshift Notebook CR From Workbench
    [Documentation]    Retrieves name of Notebook CR corresponding to a workbench
    [Arguments]     ${workbench_title}      ${namespace}
    ${result}=    Run Process
    ...    oc get notebooks.kubeflow.org -n ${namespace} -o jsonpath\='{.items[?(@.metadata.annotations.openshift\\.io/display-name\=\="${workbench_title}")].metadata.name}'
    ...    shell=yes
    RETURN    ${result.rc}    ${result.stdout}

Open Notebook Event Log
    [Documentation]    Opens the event log of a "Starting" workbench and verify an event message in UI
    [Arguments]    ${workbench_title}    ${exp_preview_text}=${NONE}
    Click Element    //tr[contains(., "${workbench_title}")]//*[@data-testid="notebook-status-text"]
    Wait Until Page Contains Element    xpath=//*[contains(.,"Workbench status")]
    IF   "${exp_preview_text}" != "${NONE}"
        Page Should Contain Element    xpath=//*[contains(.,"${exp_preview_text}")]
    END

Event Log Should Report The Failure
    [Documentation]    Checks that the Event log modal reports the
    ...                workbench start failure
    [Arguments]    ${exp_progress_text}=${NONE}    ${exp_result_text}=${NONE}
    Page Should Contain Event Log    expected_progress_text=${exp_progress_text}
    ...    expected_result_text=${exp_result_text}

Stop Workbench Startup From Event Log
    [Documentation]    Clicks the Stop button (twice) in Workbench startup event log
    Click Element    ${GENERIC_STOP_BTN_XP}
    ${stop_present}=    Run Keyword And Return Status
    ...    Page Should Contain Element    ${GENERIC_STOP_BTN_XP}
    IF    ${stop_present}    Click Element    ${GENERIC_STOP_BTN_XP}
    Wait Until Generic Modal Disappears

Close Event Log
    [Documentation]    Closes the event log (if it was not already closed)
    ${cancel_present}=    Run Keyword And Return Status
    ...    Page Should Contain Element    ${GENERIC_CANCEL_BTN_XP}
    IF    ${cancel_present}
        Click Element    ${GENERIC_CANCEL_BTN_XP}
    ELSE
        ${close_present}=    Run Keyword And Return Status
        ...    Page Should Contain Element    ${GENERIC_CANCEL_BTN_XP}
        IF    ${close_present}    Click Element    ${GENERIC_CLOSE_BTN_XP}
    END
    Wait Until Generic Modal Disappears

Page Should Contain Event Log
    [Documentation]    Checks if the event log is displayed
    [Arguments]    ${expected_progress_text}=${NONE}    ${expected_result_text}=${NONE}
    Click Element    xpath=//button[contains(.,"Event log")]
    Wait Until Generic Modal Appears
    Run Keyword And Continue On Failure    Page Should Contain    Starting workbench
    Run Keyword And Continue On Failure    Page Should Contain    Event log
    Run Keyword And Continue On Failure    Page Should Contain Element    css:ul[data-id="event-logs"]
    ${text}=    Get Text    css:ul[data-id="event-logs"]
    IF   "${expected_progress_text}" != "${NONE}"
        Page Should Contain Element
        ...    xpath=//*[@data-id="progress-bar"]//*[contains(text(),"${expected_progress_text}")]
    END
    IF   "${expected_result_text}" != "${NONE}"
        Page Should Contain Element
        ...    xpath=//*[contains(@class,"alert")]//*[contains(text(),"${expected_result_text}")]
    END
    Capture Page Screenshot

Select Workbench Number Of GPUs
    [Documentation]    Selects the container size in the workbench creation page
    [Arguments]     ${gpus}    ${gpu_type}='NVIDIA GPU'
    Wait Until Page Contains Element    ${WORKBENCH_SIZE_SIDE_MENU_BTN}
    Click Element    ${WORKBENCH_SIZE_SIDE_MENU_BTN}
    Wait Until Page Contains Element    ${WORKBENCH_ACCELERATOR_DROPDOWN_XPATH}
    Click Element    ${WORKBENCH_ACCELERATOR_DROPDOWN_XPATH}
    IF  "${gpus}" == "0"
        Click Element    xpath=//span[text()='None']
    ELSE
        # Select Accelerator Technology
        Wait Until Page Contains Element    xpath=//div[@class and text()=${gpu_type}]
        Click Element    xpath=//div[@class and text()=${gpu_type}]
        # Select number of GPU units
        ${actual_gpus}=    Get Value   ${WORKBENCH_ACCELERATOR_INPUT_XPATH}
        ${actual_gpus}=    Convert To Integer    ${actual_gpus}
        ${gpus}=    Convert To Integer    ${gpus}
        WHILE  ${actual_gpus} != ${gpus}
            IF  ${actual_gpus} < ${gpus}
                Click Element    ${WORKBENCH_ACCELERATOR_PLUS_BUTTON_XPATH}
            ELSE
                Click Element    ${WORKBENCH_ACCELERATOR_LESS_BUTTON_XPATH}
            END
            ${actual_gpus}=    Get Value   ${WORKBENCH_ACCELERATOR_INPUT_XPATH}
            ${actual_gpus}=    Convert To Integer    ${actual_gpus}
        END
    END

Edit GPU Number
    [Documentation]    Edit a workbench
    [Arguments]     ${workbench_title}    ${gpus}=1
    ODHDashboard.Click Action From Actions Menu    item_title=${workbench_title}    item_type=workbench    action=Edit
    ${status}=    Run Keyword And Return Status    Select Workbench Number Of GPUs    gpus=${gpus}
    IF    ${status} == ${FALSE}
        Click Button    ${GENERIC_CANCEL_BTN_XP}
        Fail    msg=it failed to select GPU instances
    ELSE
        Wait Until Element Is Enabled    ${WORKBENCH_CREATE_BTN_2_XP}
        Click Button    ${WORKBENCH_CREATE_BTN_2_XP}
    END

Delete Workbench From CLI
    [Documentation]    Deletes a workbench CR from CLI
    [Arguments]    ${workbench_title}    ${project_title}
    ${ns_name}=    Get Openshift Namespace From Data Science Project   project_title=${project_title}
    ${_}  ${cr_name}=    Get Openshift Notebook CR From Workbench
    ...    workbench_title=${workbench_title}  namespace=${ns_name}
    IF    "${cr_name}" == "${EMPTY}"
        Log    msg=There is probably no Workbench with Display Name equal to ${workbench_title}
        ...    level=WARN
    ELSE
        Oc Delete    kind=Notebook  name=${cr_name}  namespace=${ns_name}
        WHILE    ${TRUE}
            ${_}  ${cr_name}=    Get Openshift Notebook CR From Workbench
                ...    workbench_title=${workbench_title}  namespace=${ns_name}
            IF    "${cr_name}" == "${EMPTY}"    BREAK
            Sleep    5s    reason=let's not overload the API
        END
    END

Delete All Workbenches In Project From CLI
    [Documentation]    Deletes All Workbenches (Notebooks) in a project from CLI
    [Arguments]    ${project_title}
    ${ns_name}=    Get Openshift Namespace From Data Science Project   project_title=${project_title}
    ${result}=    Run Process    oc delete notebook -n ${ns_name} --all --timeout\=30s    shell=yes

Get Workbench Pod
    [Documentation]    Retrieves info of a workbench pod: namespace, CR resource name and pod definition
    [Arguments]    ${workbench_title}    ${project_title}
    ${ns_name}=    Get Openshift Namespace From Data Science Project   project_title=${project_title}
    ${_}  ${cr_name}=    Get Openshift Notebook CR From Workbench
    ...    workbench_title=${workbench_title}  namespace=${ns_name}
    ${pod_info}=    Oc Get    kind=Pod  name=${cr_name}-0  api_version=v1  namespace=${ns_name}
    RETURN    ${ns_name}    ${cr_name}    ${pod_info}

Delete Folder In Workbench
    [Documentation]    Deletes /opt/app-root/src/${folder} from the pod of a workbench created in
    ...    a Data Science Project.
    ...    Separate from Delete Folder In User Notebook, which execs jupyter-nb-<user>-0 in
    ...    ${NOTEBOOKS_NAMESPACE}. That naming only holds for a workbench spawned from the
    ...    JupyterHub app, so it never matches a project workbench, which is ${cr_name}-0 in the
    ...    project's own namespace.
    [Arguments]    ${workbench_title}    ${project_title}    ${folder}
    IF    $folder == ""    Fail    Delete Folder In Workbench was given no folder name
    ${ns_name}    ${cr_name}    ${_}=    Get Workbench Pod    ${workbench_title}    ${project_title}
    Run And Verify Command    oc exec ${cr_name}-0 -n ${ns_name} -- rm -rf /opt/app-root/src/${folder}

 Upload File In The Workbench
    [Documentation]    Uploads the working files inside the workbench PVC
    [Arguments]    ${workbench_title}    ${workbench_namespace}    ${filepath}
    ${rc}    ${out}=    Run And Return Rc And Output    oc cp ${EXECDIR}/${filepath} ${workbench_title}-0:/opt/app-root/src -n ${workbench_namespace}
    Should Be Equal As Integers    ${rc}    ${0}    msg=${out}
