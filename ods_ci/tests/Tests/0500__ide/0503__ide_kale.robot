*** Settings ***
Documentation    Test Suite for Kale pipelines in workbenches
Resource         ../../Resources/ODS.robot
Resource         ../../Resources/Common.robot
Resource         ../../Resources/Page/ODH/JupyterHub/JupyterHubSpawner.robot
Resource         ../../Resources/Page/ODH/JupyterHub/JupyterLabLauncher.robot
Resource         ../../Resources/Page/ODH/JupyterHub/Kale.resource
Resource         ../../Resources/Page/OCPDashboard/Builds/Builds.robot
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataScienceProject/Projects.resource
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataScienceProject/Workbenches.resource
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataScienceProject/Storages.resource
Resource         ../../Resources/CLI/DataSciencePipelines/DataSciencePipelinesBackend.resource
Resource         ../../Resources/CLI/DSCPrerequisites.resource
Resource         ../../Resources/Page/ODH/ODHDashboard/ODHDataSciencePipelines.resource
Library          Screenshot
Library          String
Library          DebugLibrary
Library          JupyterLibrary
Test Tags        DataSciencePipelines-IDE
Suite Setup      Kale Pipelines Suite Setup
Suite Teardown   Kale Pipelines Suite Teardown


*** Variables ***
${KALE_NOTEBOOK_PATH} =    ods-ci-notebooks-main/notebooks/500__jupyterhub/pipelines/v2/kale/candies_sharing.ipynb
${PRJ_TITLE} =    kale-test
${PRJ_DESCRIPTION} =    testing Kale pipeline functionality
${PV_NAME} =    ods-ci-pv-kale
${PV_DESCRIPTION} =    ods-ci-pv-kale is a PV created to test Kale in workbenches
${PV_SIZE} =    2
${ENVS_LIST} =    ${NONE}
${PROJECT_TO_DELETE} =    ${NONE}


*** Test Cases ***
Verify Pipelines Integration With Kale When Using Jupyter CPU Image
    [Documentation]    Verifies that a workbench using the Jupyter | CPU | Python 3.12 Image can be used to
    ...    compile and run a Kale pipeline from an annotated notebook
    [Tags]    Smoke
    [Timeout]    25m
    Verify Pipelines Integration With Kale Running Candies Pipeline Test
    ...    img=Jupyter | CPU | Python 3.12
    ...    pipeline_name=jupyter-cpu-candies-pipeline
    ...    workbench_timeout=600s

Verify Pipelines Integration With Kale When Using Jupyter Images
    [Documentation]    Verifies that workbenches using Jupyter images that ship Kale
    ...    (Jupyter | CPU and Jupyter | CUDA) can compile and run a Kale pipeline
    ...    Note: Code Server is excluded — it has no JupyterLab/Kale.
    ...    Note: Kale must be installed in the workbench image under test
    ...    Note: this is a templated test case
    ...    (more info at https://robotframework.org/robotframework/latest/RobotFrameworkUserGuide.html#test-templates)
    [Template]    Verify Pipelines Integration With Kale Running Candies Pipeline Test
    [Tags]    Tier1
    [Timeout]    40m
    Jupyter | CPU | Python 3.12     jupyter-cpu-tier1-candies-pipeline     600s
    Jupyter | CUDA | Python 3.12    jupyter-cuda-candies-pipeline          600s


*** Keywords ***
Kale Pipelines Suite Setup    # robocop: off=too-many-calls-in-keyword
    [Documentation]    Suite Setup. The project and the pipeline server are created from the CLI.
    Set Library Search Order    SeleniumLibrary
    RHOSi Setup
    Require DSC Components Ready    aipipelines    workbenches    dashboard
    Set Suite Variable    ${USERNAME}    ${TEST_USER_3.USERNAME}
    Set Suite Variable    ${PASSWORD}    ${TEST_USER_3.PASSWORD}
    Launch Data Science Project Main Page    username=${USERNAME}    password=${PASSWORD}
    ${project_name_complete}=    Create Data Science Project From CLI    name=${PRJ_TITLE}
    ...    description=${PRJ_DESCRIPTION}    randomize_name=${TRUE}    as_user=${USERNAME}
    Set Suite Variable    ${PRJ_TITLE}            ${project_name_complete}
    Set Suite Variable    ${PROJECT_TO_DELETE}    ${project_name_complete}
    Ensure Kale Project Can Pull Red Hat Images    ${PRJ_TITLE}
    Create Pipeline Server From CLI    project_title=${PRJ_TITLE}
    ...    aws_access_key=${S3.AWS_ACCESS_KEY_ID}    aws_secret_access=${S3.AWS_SECRET_ACCESS_KEY}
    ...    aws_bucket_name=ods-ci-ds-pipelines
    # Optional: set KALE_PATCH_PIPELINE_IMAGES=${TRUE} plus PIPELINE_*_IMAGE vars to override DSPA images.
    ${patch_pipeline_images}=    Get Variable Value    ${KALE_PATCH_PIPELINE_IMAGES}    ${FALSE}
    IF    ${patch_pipeline_images}
        Maybe Patch Kale Pipeline Server Images    ${PRJ_TITLE}
    END
    Wait Until Kale Pipeline Server Is Deployed    namespace=${PRJ_TITLE}
    Sleep    15s    reason=Wait until pipeline server is detected by dashboard

Kale Pipelines Suite Teardown
    [Documentation]    If anything in the suite fails, this collects pipeline diagnostics,
    ...    and then it closes the browser and deletes the test project.
    IF    $PROJECT_TO_DELETE is not None
        IF    $SUITE_STATUS == 'FAIL'
            Log Pipeline Diagnostics    ${PROJECT_TO_DELETE}
        END
        Delete Project Via CLI By Display Name    displayed_name=${PROJECT_TO_DELETE}
    END
    Close All Browsers

Verify Pipelines Integration With Kale Running Candies Pipeline Test     # robocop: off=too-many-calls-in-keyword
    [Documentation]    Creates and starts a workbench using ${img}, opens the candies_sharing Kale sample notebook,
    ...    compiles and runs the pipeline, then verifies the run completes in the dashboard
    [Arguments]    ${img}    ${pipeline_name}    ${workbench_timeout}=600s
    # pipeline_name keeps Smoke/Tier1 workbench + PVC identities unique when they share an image
    ${workbench_title}=    Set Variable    kale_${pipeline_name}
    ${pv_name}=    Set Variable    ${PV_NAME}_${pipeline_name}
    # version=${NONE} skips the image version dropdown check; not in scope for a pipelines test
    Create Workbench    workbench_title=${workbench_title}    workbench_description=Kale test
    ...                 prj_title=${PRJ_TITLE}    image_name=${img}    hardware_profile=default-profile
    ...                 version=${NONE}
    ...                 storage=Persistent  pv_existent=${FALSE}
    ...                 pv_name=${pv_name}  pv_description=${PV_DESCRIPTION}  pv_size=${PV_SIZE}
    ...                 envs=${ENVS_LIST}
    Start Workbench     workbench_title=${workbench_title}    timeout=${workbench_timeout}
    ${dashboard_window}=    Launch And Access Workbench    workbench_title=${workbench_title}
    ${repo_url}=    Get Variable Value    ${GIT_HTTPS_URL}    ${EMPTY}
    IF    '${repo_url}' == '${EMPTY}'
        ${repo_url}=    Set Variable    https://github.com/redhat-rhods-qe/ods-ci-notebooks-main
    ELSE
        ${repo_url}=    Set Variable    ${repo_url}ods-ci-notebooks-main.git
    END
    Clone Git Repository And Open    ${repo_url}    ${KALE_NOTEBOOK_PATH}  # robocop: disable
    ...    workbench_title=${workbench_title}    project_title=${PRJ_TITLE}
    # Some images have Kale installed but its JupyterLab extension disabled by default
    Enable Kale Extension    notebook_path=${KALE_NOTEBOOK_PATH}
    ...    workbench_title=${workbench_title}    project_title=${PRJ_TITLE}
    Verify Kale Notebook Elements
    Open Kale Panel
    Enable Kale
    Compile And Run Kale Pipeline    pipeline_name=${pipeline_name}
    # Workbench opens in a new browser tab; dashboard menu navigation needs the original tab.
    Switch Window    ${dashboard_window}
    # Same project-selector caveat as Elyra: sticky state may point at another project.
    Menu.Navigate To Page    Develop & train    Pipelines    Runs
    Select Pipeline Project By Name    ${PRJ_TITLE}
    Verify Kale Pipeline Run Is Completed    pipeline_name=${pipeline_name}
    [Teardown]    Verify Pipelines Integration With Kale Teardown    ${workbench_title}

Verify Pipelines Integration With Kale Teardown
    [Documentation]    Closes all browsers and stops the running workbench
    [Arguments]    ${workbench_title}
    Close All Browsers
    Launch Data Science Project Main Page
    Open Data Science Project Details Page       project_title=${PRJ_TITLE}    tab_id=workbenches
    # Warn only: an early test failure can leave the workbench missing or never started, and the
    # suite teardown deletes the whole project anyway. A hard failure here would mask the real one.
    Run Keyword And Warn On Failure    Stop Workbench    workbench_title=${workbench_title}
