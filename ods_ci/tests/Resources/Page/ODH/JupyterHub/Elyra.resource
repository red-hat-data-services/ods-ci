*** Settings ***
Documentation    Keywords to interact with Elyra in JupyterLab
Resource         ../../LoginPage.robot
Resource         JupyterLabLauncher.robot
Library          SeleniumLibrary
Library          OperatingSystem


*** Variables ***
${SVG_CANVAS} =    //*[name()="svg" and @class="svg-area"]
${SVG_INTERACTABLE} =    /*[name()="g" and @class="d3-canvas-group"]
${SVG_PIPELINE_NODES} =    /*[name()="g" and @class="d3-nodes-links-group"]
${SVG_SINGLE_NODE} =    /*[name()="g" and contains(@class, "d3-draggable")]
${PROPERTIES_PANEL_BTN} =    //div[@class="toolbar-right-bar"]//button[@class="bx--btn bx--btn--ghost"]
${ELYRA_DIALOG} =    //form[@class="elyra-dialog-form"]
${ELYRA_RUNTIME_PLATFORM} =    //select[@id="runtime_platform"]
${ELYRA_PIPELINE_NAME} =    //input[@id="pipeline_name"]
${ELYRA_RUNTIME_CONFIG} =    //select[@id="runtime_config"]
${ELYRA_DIRTY_TAB_XP} =    xpath=//li[contains(@class,"lm-TabBar-tab") and contains(@class,"lm-mod-current") and contains(@class,"jp-mod-dirty")]    # robocop: off=line-too-long


*** Keywords ***
Maybe Migrate Pipeline
    [Documentation]    Outdated pipelines need to be migrated to the newer Elyra version
    ${popup} =    Run Keyword And Return Status    Page Should Contain Element    //div[.="Migrate pipeline?"]
    IF    ${popup}==True
        Click Element    //button[.="OK"]
        Save Pipeline Changes
    END


Patch Elyra Sample Pipeline Pip Index For Disconnected Cluster
    [Documentation]    Points the sample pipeline's default pip env vars at the private mirror
    ...    of a disconnected cluster ( ${PIP_INDEX_URL} / ${PIP_TRUSTED_HOST} from test variables ).
    ...
    ...    The sample ships pipeline_defaults env_vars with PIP_INDEX_URL=pypi.org and
    ...    PIP_EXTRA_INDEX_URL=console.redhat.com. On an air-gapped cluster pip cannot reach either
    ...    index: the notebooks' pip3 install cells fail silently after burning the whole retry
    ...    budget (~8 minutes per cell) and the steps die importing packages the runtime image does
    ...    not ship (statsmodels, seaborn). Elyra compiles the pipeline_defaults env_vars into every
    ...    notebook step container, so replacing them with the mirror values makes the plain
    ...    pip3 install cells work unchanged.
    ...
    ...    No-op when ${PIP_INDEX_URL} is not set (connected clusters are unaffected).
    [Arguments]    ${project_title}    ${pipeline_rel_path}
    ${pip_index_url} =    Get Variable Value    $PIP_INDEX_URL    ${EMPTY}
    ${pip_trusted_host} =    Get Variable Value    $PIP_TRUSTED_HOST    ${EMPTY}
    IF    '${pip_index_url}' == '${EMPTY}'    RETURN
    ${rc}    ${notebook} =    Run And Return Rc And Output
    ...    oc get notebook -n ${project_title} -o jsonpath='{.items[0].metadata.name}'
    Should Be Equal As Integers    ${rc}    0    msg=Could not find the workbench notebook: ${notebook}
    ${notebook_pod} =    Set Variable    ${notebook}-0
    ${patch_script} =    Set Variable    tests/Resources/Files/patch_elyra_pipeline_pip_index.py
    ${rc}    ${output} =    Run And Return Rc And Output
    ...    oc cp ${patch_script} ${project_title}/${notebook_pod}:/tmp/patch_elyra_pipeline_pip_index.py
    Should Be Equal As Integers    ${rc}    0
    ...    msg=Could not copy ${patch_script} into ${notebook_pod}: ${output}
    # One argument: OperatingSystem.Run And Return Rc And Output rejects a command split
    # across two continuation lines (dryrun: expected 1 argument, got 2).
    ${patch_command} =    Catenate
    ...    oc exec ${notebook_pod} -n ${project_title} -- python3 /tmp/patch_elyra_pipeline_pip_index.py
    ...    /opt/app-root/src/${pipeline_rel_path} ${pip_index_url} ${pip_trusted_host}
    ${rc}    ${output} =    Run And Return Rc And Output    ${patch_command}
    Should Be Equal As Integers    ${rc}    0    msg=Could not patch the sample pipeline: ${output}
    Should Contain    ${output}    PIP_INDEX_URL=${pip_index_url}
    Log    ${output}    console=yes
    # JupyterLab opened the pre-patch pipeline in the editor when the repo was cloned:
    # reload it so the pipeline is compiled from the patched file when it is run.
    Reload Page
    Wait Until JupyterLab Is Loaded    timeout=90
    Maybe Close Popup
    Open With JupyterLab Menu    File    Open from Path…
    Input Text    xpath=//input[@placeholder="/path/relative/to/jlab/root"]    ${pipeline_rel_path}
    Click Element    xpath://div[.="Open"]

# This functionality is currently bugged, disabling the keyword for the time being
# Set Runtime Image In Pipeline Properties
#     [Documentation]    Sets a default runtime image for the pipeline (currently bugged)
#     [Arguments]    ${runtime_image}=Datascience with Python 3.8 (UBI8)
#     Open Properties Panel
#     Click Element    xpath=//div[.="Pipeline Properties"]
#     Wait Until Page Contains Element    xpath=//div[@id="root_pipeline_defaults_runtime_image"]
#     Click Element    xpath=//select[@id="root_pipeline_defaults_runtime_image"]
#     Click Element    xpath=//option[.="${runtime_image}"]
#     Close Properties Panel
#     Save Pipeline Changes

Open Properties Panel
    [Documentation]    Opens the Pipeline/Node properties panel (if closed)
    ${panel_open} =    Run Keyword And Return Status    Page Should Contain Element
    ...    xpath=//div[.="Pipeline Properties"]
    IF    ${panel_open}==False
        Click Element    xpath=${PROPERTIES_PANEL_BTN}
        Wait Until Page Contains Element    xpath=//div[.="Pipeline Properties"]
    END

Close Properties Panel
    [Documentation]    Closes the Pipeline/Node properties panel (if open)
    ${panel_open} =    Run Keyword And Return Status    Page Should Contain Element
    ...    xpath=//div[.="Pipeline Properties"]
    IF    ${panel_open}==True
        Click Element    xpath=${PROPERTIES_PANEL_BTN}
        Wait Until Page Does Not Contain Element    xpath=//div[.="Pipeline Properties"]
    END

Save Pipeline Changes
    [Documentation]    Saves the pipeline, then confirms it either reported a save or has no
    ...    unsaved changes left. Checks the "Saving completed" notification and also verifies
    ...    that the editor is no longer dirty. Both are checked because they cover different cases.
    Click Element    xpath=//div[contains(@class, 'save-action')]/button
    ${notified} =    Run Keyword And Return Status
    ...    Wait Until Page Contains    Saving completed    timeout=10s
    IF    ${notified}    RETURN
    ${clean} =    Run Keyword And Return Status
    ...    Wait Until Page Does Not Contain Element    ${ELYRA_DIRTY_TAB_XP}    timeout=10s
    IF    ${clean}    RETURN
    Capture Page Screenshot
    Fail    [TEST] Pipeline save did not complete: no "Saving completed" notification and the editor still has unsaved changes    # robocop: off=line-too-long

Run Pipeline
    [Documentation]    Submits the pipeline for a run
    [Arguments]    ${runtime_config}=Pipeline    ${pipeline_name}=hello-generic-world
    Click Run Button
    Set Pipeline Name    ${pipeline_name}
    Select Runtime Config    ${runtime_config}
    # "OK" is for Elyra 3 ; "Ok" is for Elyra 4
    Click Element    xpath=//button[.="Ok" or .="OK"]

Click Run Button
    [Documentation]    Click the `Run` button in Elyra
    Sleep    5s    msg=Wait pipeline changes to get saved
    Click Element    xpath=//button[@aria-label="Run Pipeline"]
    Wait Until Page Contains Element    xpath=${ELYRA_DIALOG}

# This selector has been removed, leaving the keyword here in case it is added back in
# Select Runtime Platform
#     [Documentation]    Selects the runtime platform when submitting a pipeline run
#     [Arguments]    ${runtime_platform}
#     Wait Until Page Contains Element    xpath=${ELYRA_DIALOG}${ELYRA_RUNTIME_PLATFORM}
#     Click Element    xpath=${ELYRA_DIALOG}${ELYRA_RUNTIME_PLATFORM}
#     Click Element
#     ...    xpath=${ELYRA_DIALOG}${ELYRA_RUNTIME_PLATFORM}/option[@value="${runtime_platform}"]

Set Pipeline Name
    [Documentation]    Changes the pipeline name when submitting it to be run, if the name is different from the default
    [Arguments]    ${pipeline_name}
    Wait Until Page Contains Element   xpath=${ELYRA_DIALOG}${ELYRA_PIPELINE_NAME}
    ${current_name} =    Get Element Attribute    xpath=${ELYRA_DIALOG}${ELYRA_PIPELINE_NAME}
    ...    value
    IF    "${pipeline_name}" != "${current_name}"
        Input Text    xpath=${ELYRA_DIALOG}${ELYRA_PIPELINE_NAME}    ${pipeline_name}
    END

Select Runtime Config
    [Documentation]    Selects the runtime config when submitting a pipeline run
    [Arguments]    ${runtime_config}=test
    Wait Until Page Contains Element   xpath=${ELYRA_DIALOG}${ELYRA_RUNTIME_CONFIG}
    Click Element    xpath=${ELYRA_DIALOG}${ELYRA_RUNTIME_CONFIG}
    Click Element
    ...    xpath=${ELYRA_DIALOG}${ELYRA_RUNTIME_CONFIG}/option[.="${runtime_config}"]

Get Pipeline Run Name
    [Documentation]    Gets the run ID after a pipeline is successfully submitted
    ${job_id} =    Get Text    xpath=//a[.="Run Details."]/../following-sibling::p
    ${job_id} =    Fetch From Right    ${job_id}    /
    ${job_id} =    Fetch From Left    ${job_id}    working directory
    ${job_id} =    Strip String    ${job_id}
    RETURN    ${job_id}

Switch To Pipeline Execution Page
    [Documentation]    Moves to the Kubeflow Pipelines page for the details of a pipeline run
    Click Element    xpath=//a[.="Run Details."]
    ${handle} =    Switch Window    NEW
    ${oauth_prompt_visible} =  Is OpenShift OAuth Login Prompt Visible
    IF  ${oauth_prompt_visible}  Click Button  Log in with OpenShift
    ${login-required} =  Is OpenShift Login Visible
    IF  ${login-required}  Login To Openshift  ${TEST_USER.USERNAME}    ${TEST_USER.PASSWORD}    ${TEST_USER.AUTH_TYPE}
    Verify Service Account Authorization Not Required
    RETURN    ${handle}

Set Runtime Image In All Nodes
    [Documentation]    Sets the runtime image in the properties of all nodes of a pipeline
    [Arguments]    ${runtime_image}=Datascience with Python 3.8 (UBI8)
    @{tmp} =    Get WebElements    xpath=${SVG_CANVAS}${SVG_INTERACTABLE}${SVG_PIPELINE_NODES}${SVG_SINGLE_NODE}
    FOR    ${index}    ${node}    IN ENUMERATE    @{tmp}
        @{nodes} =    Get WebElements    xpath=${SVG_CANVAS}${SVG_INTERACTABLE}${SVG_PIPELINE_NODES}${SVG_SINGLE_NODE}
        Log    ${nodes}[${index}]
        Set Runtime Image In Node Properties   ${nodes}[${index}]    ${runtime_image}
    END

Set Runtime Image In Node Properties
    [Documentation]    Sets the runtime image in the properties of a pipeline node
    [Arguments]    ${node}    ${runtime_image}=Datascience with Python 3.8 (UBI8)
    Click Element    ${node}
    Open Properties Panel
    Click Element    xpath=//div[@title="Edit node properties"]
    Wait Until Page Contains Element    xpath=//div[@id="root_component_parameters_runtime_image"]
    Click Element    xpath=//select[@id="root_component_parameters_runtime_image"]
    Click Element    xpath=//option[.="${runtime_image}"]
    Close Properties Panel
    Save Pipeline Changes
