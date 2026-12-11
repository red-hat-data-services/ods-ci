*** Settings ***
Documentation    Test Suite for Elyra pipelines in workbenches
Resource         ../../Resources/ODS.robot
Resource         ../../Resources/Common.robot
Resource         ../../Resources/Page/ODH/JupyterHub/JupyterHubSpawner.robot
Resource         ../../Resources/Page/ODH/JupyterHub/JupyterLabLauncher.robot
Resource         ../../Resources/Page/ODH/JupyterHub/Elyra.resource
Resource         ../../Resources/Page/OCPDashboard/Builds/Builds.robot
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataScienceProject/Projects.resource
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataScienceProject/Workbenches.resource
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataScienceProject/Storages.resource
Resource         ../../Resources/CLI/DataSciencePipelines/DataSciencePipelinesBackend.resource
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataSciencePipelines.resource
Library          Screenshot
Library          String
Library          DebugLibrary
Library          JupyterLibrary
Test Tags        DataSciencePipelines-IDE
Suite Setup      Elyra Pipelines Suite Setup
Suite Teardown   Elyra Pipelines Suite Teardown


*** Variables ***
${SVG_CANVAS} =    //*[name()="svg" and @class="svg-area"]
${SVG_INTERACTABLE} =    /*[name()="g" and @class="d3-canvas-group"]
${SVG_PIPELINE_NODES} =    /*[name()="g" and @class="d3-nodes-links-group"]
${SVG_SINGLE_NODE} =    /*[name()="g" and contains(@class, "d3-draggable")]
${PRJ_TITLE} =    elyra-test
${PRJ_DESCRIPTION} =    testing Elyra pipeline functionality
${PV_NAME} =    ods-ci-pv-elyra
${PV_DESCRIPTION} =    ods-ci-pv-elyra is a PV created to test Elyra in workbenches
${PV_SIZE} =    2
${ENVS_LIST} =    ${NONE}


*** Test Cases ***
Verify Pipelines Integration With Elyra When Using Standard Data Science Image
    [Documentation]    Verifies that a workbench using the Jupyter | Data Science | CPU | Python 3.12 Image can be used to
    ...    create and run a Pipeline
    [Tags]    Smoke    ODS-2197
    [Timeout]    30m
    Verify Pipelines Integration With Elyra Running Hello World Pipeline Test
    ...    img=Jupyter | Data Science | CPU | Python 3.12
    ...    runtime_image=Runtime | Datascience | CPU | Python 3.12 | Latest
    ...    pipeline_name=standard-data-science-pipeline

Verify Pipelines Integration With Elyra When Using Standard Data Science Based Images
    [Documentation]    Verifies that a workbench using an image based on the Jupyter | Data Science | CPU | Python 3.12 Image
    ...    can be used to create and run a Pipeline
    ...    Note: this a templated test case
    ...    (more info at https://robotframework.org/robotframework/latest/RobotFrameworkUserGuide.html#test-templates)
    [Template]    Verify Pipelines Integration With Elyra Running Hello World Pipeline Test
    [Tags]        Tier1    ODS-2271
    [Timeout]     40m
    Jupyter | PyTorch | CUDA | Python 3.12       Runtime | Datascience | CPU | Python 3.12 | Latest    pytorch-pipeline      600s
    Jupyter | TensorFlow | CUDA | Python 3.12    Runtime | Datascience | CPU | Python 3.12 | Latest    tensorflow-pipeline   600s
    Jupyter | TrustyAI | CPU | Python 3.12       Runtime | Datascience | CPU | Python 3.12 | Latest    trustyai-pipeline     600s


*** Keywords ***
Elyra Pipelines Suite Setup    # robocop: off=too-many-calls-in-keyword
    [Documentation]    Suite Setup. The project and the pipeline server are created from the CLI.
    Set Library Search Order    SeleniumLibrary
    RHOSi Setup
    Set Suite Variable    ${USERNAME}    ${TEST_USER_3.USERNAME}
    Set Suite Variable    ${PASSWORD}    ${TEST_USER_3.PASSWORD}
    Launch Data Science Project Main Page    username=${USERNAME}    password=${PASSWORD}
    ${project_name_complete}=    Create Data Science Project From CLI    name=${PRJ_TITLE}
    ...    description=${PRJ_DESCRIPTION}    randomize_name=${TRUE}    as_user=${USERNAME}
    Set Suite Variable    ${PRJ_TITLE}            ${project_name_complete}
    Set Suite Variable    ${PROJECT_TO_DELETE}    ${project_name_complete}
    Create Pipeline Server From CLI    project_title=${PRJ_TITLE}
    ...    aws_access_key=${S3.AWS_ACCESS_KEY_ID}    aws_secret_access=${S3.AWS_SECRET_ACCESS_KEY}
    ...    aws_bucket_name=ods-ci-ds-pipelines
    DataSciencePipelinesBackend.Wait Until Pipeline Server Is Deployed    namespace=${PRJ_TITLE}
    Sleep    15s    reason=Wait until pipeline server is detected by dashboard

Elyra Pipelines Suite Teardown
    [Documentation]    If anything in the suite fails, this collects pipeline diagnostics,
    ...    and then it closes the browser and deletes the test project.
    IF    '${SUITE_STATUS}' == 'FAIL'
        Log Pipeline Diagnostics    ${PRJ_TITLE}
    END
    Delete Project Via CLI By Display Name    displayed_name=${PROJECT_TO_DELETE}
    Close All Browsers

Verify Pipelines Integration With Elyra Running Hello World Pipeline Test     # robocop: off=too-many-calls-in-keyword
    [Documentation]    Creates and starts a workbench using ${img} and verifies that the Hello World sample pipeline
    ...    runs successfully
    [Arguments]    ${img}    ${runtime_image}    ${pipeline_name}    ${workbench_timeout}=300s
    Create Workbench    workbench_title=elyra_${img}    workbench_description=Elyra test
    ...                 prj_title=${PRJ_TITLE}    image_name=${img}    hardware_profile=default-profile
    ...                 storage=Persistent  pv_existent=${FALSE}
    ...                 pv_name=${PV_NAME}_${img}  pv_description=${PV_DESCRIPTION}  pv_size=${PV_SIZE}
    ...                 envs=${ENVS_LIST}
    Start Workbench     workbench_title=elyra_${img}    timeout=${workbench_timeout}
    Launch And Access Workbench    workbench_title=elyra_${img}
    ${repo_url}=    Get Variable Value    ${GIT_HTTPS_URL}    ${EMPTY}
    IF    '${repo_url}' == '${EMPTY}'
        ${repo_url}=    Set Variable    https://github.com/redhat-rhods-qe/ods-ci-notebooks-main
    ELSE
        ${repo_url}=    Set Variable    ${repo_url}ods-ci-notebooks-main.git
    END
    Clone Git Repository And Open    ${repo_url}
    ...    ods-ci-notebooks-main/notebooks/500__jupyterhub/pipelines/v2/elyra/disconnected/run-pipelines-on-data-science-pipelines/hello-generic-world.pipeline  # robocop: disable
    ...    workbench_title=elyra_${img}    project_title=${PRJ_TITLE}
    Patch Elyra Sample Pipeline Pip Index For Disconnected Cluster    project_title=${PRJ_TITLE}
    ...    pipeline_rel_path=ods-ci-notebooks-main/notebooks/500__jupyterhub/pipelines/v2/elyra/disconnected/run-pipelines-on-data-science-pipelines/hello-generic-world.pipeline  # robocop: disable
    Verify Hello World Pipeline Elements
    Set Runtime Image In All Nodes    runtime_image=${runtime_image}
    Run Pipeline    pipeline_name=${pipeline_name}
    Wait Until Page Contains Element    xpath=//a[.="Run Details."]    timeout=30s
    ${pipeline_run_name} =    Get Pipeline Run Name
    Switch To Pipeline Execution Page
    # We opened the Run Details page, now we validate the pipeline name is displayed
    Wait Until Page Contains    ${pipeline_run_name}    timeout=20s
    Log    Successfully validated Run Details link for pipeline: ${pipeline_run_name}
    # We need to navigate to the page because the project name hold a state
    # In a fresh cluster, if not state found, it will select the first one
    # In this case, the first could not be the project created
    Menu.Navigate To Page    Develop & train    Pipelines    Pipeline definitions
    Select Pipeline Project By Name    ${PRJ_TITLE}
    Log    ${pipeline_run_name}
    Verify Pipeline Run Is Completed    ${pipeline_run_name}    timeout=15m
    ...    project_title=${PRJ_TITLE}    pipeline_name=${pipeline_name}
    [Teardown]    Verify Pipelines Integration With Elyra Teardown    ${img}

Verify Pipelines Integration With Elyra Teardown
    [Documentation]    Closes all browsers and stops the running workbench
    [Arguments]    ${img}
    Close All Browsers
    Launch Data Science Project Main Page
    Open Data Science Project Details Page       project_title=${PRJ_TITLE}    tab_id=workbenches
    Stop Workbench    workbench_title=elyra_${img}

Verify Hello World Pipeline Elements
    [Documentation]    Verifies that the example pipeline is displayed correctly by Elyra
    Wait Until Page Contains Element    xpath=${SVG_CANVAS}     timeout=10s
    Maybe Migrate Pipeline
    Page Should Contain Element    xpath=${SVG_CANVAS}${SVG_INTERACTABLE}${SVG_PIPELINE_NODES}${SVG_SINGLE_NODE}//span[.="load-weather-data"]  # robocop: disable
    Page Should Contain Element    xpath=${SVG_CANVAS}${SVG_INTERACTABLE}${SVG_PIPELINE_NODES}${SVG_SINGLE_NODE}//span[.="part-1---data-cleaning.ipynb"]  # robocop: disable
    Page Should Contain Element    xpath=${SVG_CANVAS}${SVG_INTERACTABLE}${SVG_PIPELINE_NODES}${SVG_SINGLE_NODE}//span[.="part-2---data-analysis.ipynb"]  # robocop: disable
    Page Should Contain Element    xpath=${SVG_CANVAS}${SVG_INTERACTABLE}${SVG_PIPELINE_NODES}${SVG_SINGLE_NODE}//span[.="part-3---time-series-forecasting.ipynb"]  # robocop: disable

Select Pipeline Project By Name
    [Documentation]    Select the project by project name
    [Arguments]    ${project_name}
    ${project_menu}=    Set Variable    xpath://*[@data-testid="project-selector-toggle"]
    Wait until Element is Visible    ${project_menu}   timeout=20
    Click Element    ${project_menu}
    ${menu_item}=    Set Variable    xpath://*[@role="menuitem" and string()="${project_name}"]
    Wait until Element is Visible    ${menu_item}    timeout=20
    Wait until Element is Enabled    ${menu_item}    timeout=20
    Click Element    ${menu_item}
