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
${KALE_RUNTIME_IMAGESTREAM_TAG} =    runtime-datascience:datascience
${PRJ_TITLE} =    kale-test
${PRJ_DESCRIPTION} =    testing Kale pipeline functionality
${PV_NAME} =    ods-ci-pv-kale
${PV_DESCRIPTION} =    ods-ci-pv-kale is a PV created to test Kale in workbenches
${PV_SIZE} =    2
${ENVS_LIST} =    ${NONE}


*** Test Cases ***
Verify Pipelines Integration With Kale When Using Standard Data Science Image
    [Documentation]    Verifies that a workbench using the Jupyter | Data Science | CPU | Python 3.12 Image can be used to
    ...    compile and run a Kale pipeline from an annotated notebook
    [Tags]    Smoke
    [Timeout]    25m
    Verify Pipelines Integration With Kale Running Candies Pipeline Test
    ...    img=Jupyter | Data Science | CPU | Python 3.12
    ...    pipeline_name=standard-data-science-candies-pipeline
    ...    workbench_timeout=1200s

Verify Pipelines Integration With Kale When Using Standard Data Science Based Images
    [Documentation]    Verifies that a workbench using an image based on the Jupyter | Data Science | CPU | Python 3.12 Image
    ...    can be used to compile and run a Kale pipeline from an annotated notebook
    ...    Note: Kale must be installed in the workbench image under test
    ...    Note: this is a templated test case
    ...    (more info at https://robotframework.org/robotframework/latest/RobotFrameworkUserGuide.html#test-templates)
    [Template]    Verify Pipelines Integration With Kale Running Candies Pipeline Test
    [Tags]    Tier1
    [Timeout]    40m
    Jupyter | PyTorch | CUDA | Python 3.12       pytorch-candies-pipeline      600s
    Jupyter | TensorFlow | CUDA | Python 3.12    tensorflow-candies-pipeline   600s
    Jupyter | TrustyAI | CPU | Python 3.12       trustyai-candies-pipeline     600s


*** Keywords ***
Kale Pipelines Suite Setup    # robocop: off=too-many-calls-in-keyword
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
    Maybe Set Kale Default Base Image Env For Disconnected Cluster


Maybe Set Kale Default Base Image Env For Disconnected Cluster
    [Documentation]    On a disconnected cluster the default base image of the Kale steps cannot be
    ...    pulled. Nothing sets KALE_DEFAULT_BASE_IMAGE, so the workbench's Kale compile falls back
    ...    to the plain python:3.12 default; the run's user-code containers then reference
    ...    registry.access.redhat.com/ubi9 (or docker.io), which the air-gapped nodes block
    ...    outright (registries.conf), leaving the step pod in ImagePullBackOff and the run stuck
    ...    without a terminal state. Point KALE_DEFAULT_BASE_IMAGE at the same runtime image the
    ...    Elyra test selects (the runtime-datascience ImageStream resolved to its cluster-mirrored,
    ...    digested reference) so the compile bakes a locally pullable image into every step.
    ...    Connected clusters are unaffected: the keyword returns before touching anything.
    ${is_disconnected}=    Is Disconnected Cluster
    IF    not ${is_disconnected}    RETURN
    ${image_command}=    Catenate
    ...    oc get imagestreamtag ${KALE_RUNTIME_IMAGESTREAM_TAG} -n ${APPLICATIONS_NAMESPACE}
    ...    -o jsonpath={.image.dockerImageReference}
    ${rc}    ${image_reference}=    Run And Return Rc And Output
    ...    ${image_command}
    Should Be Equal As Integers    ${rc}    0
    ...    msg=Could not resolve the runtime image from ${KALE_RUNTIME_IMAGESTREAM_TAG}: ${image_reference}
    Set Suite Variable    ${KALE_DEFAULT_BASE_IMAGE}    ${image_reference}
    Log    msg=KALE_DEFAULT_BASE_IMAGE=${image_reference}    console=yes

Maybe Patch Workbench With Kale Default Base Image
    [Documentation]    Sets KALE_DEFAULT_BASE_IMAGE on the just-created workbench via oc,
    ...    taken from ${KALE_DEFAULT_BASE_IMAGE} when Maybe Set Kale Default Base Image Env For
    ...    Disconnected Cluster resolved it (the Kale compile inside the workbench pod reads this
    ...    env var). The Notebook CR is patched directly because the environment-variable path of
    ...    the workbench creation form is broken on the current dashboard (Add Environment Variables
    ...    In Workbench waits for a PF4-style options-menu button the 3.6 form no longer renders);
    ...    the resulting rollout happens while the workbench is still starting, so the following
    ...    Start Workbench wait covers it. No-op when ${KALE_DEFAULT_BASE_IMAGE} is unset
    ...    (connected clusters are unaffected).
    [Arguments]    ${workbench_title}    ${project_title}
    # $name is required. ${name} is substituted before the keyword runs, so the
    # image reference would be looked up as a variable and this would return empty.
    ${kale_base_image}=    Get Variable Value    $KALE_DEFAULT_BASE_IMAGE    ${EMPTY}
    IF    '${kale_base_image}' == '${EMPTY}'    RETURN
    ${rc}    ${notebook_name}=    Run And Return Rc And Output
    ...    oc get notebook -n ${project_title} -o jsonpath='{.items[0].metadata.name}'
    Should Be Equal As Integers    ${rc}    0
    ...    msg=Could not find the ${workbench_title} notebook in ${project_title}: ${notebook_name}

    # The workbench image ships a Kale JupyterLab user-setting that takes precedence
    # over the env var: user-settings/.../kale-settings.jupyterlab-settings sets
    # defaultBaseImage to "ubi9/python-312" - unresolvable on the disconnected
    # cluster. Rewrite it in place (the file lives on the workbench PVC) before
    # the env-patch rollout restarts JupyterLab, so the fresh session compiles
    # steps with the digested mirror image.
    ${settings_path}=    Catenate    SEPARATOR=/
    ...    /opt/app-root/src/.jupyter/lab/user-settings
    ...    jupyterlab-kubeflow-kale/kale-settings.jupyterlab-settings
    Wait Until Keyword Succeeds    18x    10s    Kale Workbench Pod Should Be Ready
    ...    ${project_title}    ${notebook_name}
    ${copy_cmd}=    Catenate
    ...    oc cp tests/Resources/Files/patch_kale_default_base_image.py
    ...    ${project_title}/${notebook_name}-0:/tmp/patch_kale_default_base_image.py
    ${rc}    ${output}=    Run And Return Rc And Output    ${copy_cmd}
    Should Be Equal As Integers    ${rc}    0    msg=Could not copy the settings helper: ${output}
    ${patch_cmd}=    Catenate
    ...    oc exec ${notebook_name}-0 -n ${project_title} -c ${notebook_name} --
    ...    python3 /tmp/patch_kale_default_base_image.py ${settings_path} ${kale_base_image}
    ${rc}    ${output}=    Run And Return Rc And Output    ${patch_cmd}
    Should Be Equal As Integers    ${rc}    0    msg=Could not patch the Kale setting: ${output}
    Log    msg=Kale defaultBaseImage setting patched to ${kale_base_image}    console=yes
    # Also give the compiler the pip-mirror env vars it reads when generating
    # components (kale.utils.compute_pip_index_urls): without them every step
    # pip-installs its SDK deps from pypi.org - unreachable here (verified live:
    # launcher retrying /simple/protobuf against pypi.org from the step pod).
    ${pip_index_url}=    Get Variable Value    $PIP_INDEX_URL    ${EMPTY}
    ${pip_trusted_host}=    Get Variable Value    $PIP_TRUSTED_HOST    ${EMPTY}
    # env/- appends one object. A list in "value" is rejected by the API.
    ${patch}=    Catenate
    ...    oc patch notebook ${notebook_name} -n ${project_title} --type=json
    ...    -p='[{"op": "add", "path": "/spec/template/spec/containers/0/env/-",
    ...    "value": {"name": "KALE_DEFAULT_BASE_IMAGE", "value": "${kale_base_image}"}},
    ...    {"op": "add", "path": "/spec/template/spec/containers/0/env/-",
    ...    "value": {"name": "KALE_PIP_INDEX_URLS", "value": "${pip_index_url}"}},
    ...    {"op": "add", "path": "/spec/template/spec/containers/0/env/-",
    ...    "value": {"name": "KALE_PYPI_PROD_URL", "value": "${pip_index_url}"}},
    ...    {"op": "add", "path": "/spec/template/spec/containers/0/env/-",
    ...    "value": {"name": "KALE_PIP_TRUSTED_HOSTS", "value": "${pip_trusted_host}"}}]'
    ${rc}    ${output}=    Run And Return Rc And Output    ${patch}
    Should Be Equal As Integers    ${rc}    0    msg=Could not patch the notebook: ${output}
    Log    msg=KALE_DEFAULT_BASE_IMAGE=${kale_base_image} (set on the workbench via CLI)    console=yes
    # The env change re-rolls the workbench pod. Wait for the new pod to be Ready so
    # the following Launch And Access Workbench does not race the JupyterLab boot.
    Wait Until Keyword Succeeds    45x    10s    Kale Workbench Pod Should Be Ready
    ...    ${project_title}    ${notebook_name}


Kale Workbench Pod Should Be Ready
    [Documentation]    Returns without error when the workbench pod (and its JupyterLab
    ...    container) is Ready again after the KALE_DEFAULT_BASE_IMAGE env rollout.
    [Arguments]    ${project_title}    ${notebook_name}
    ${probe}=    Catenate
    ...    oc get pod ${notebook_name}-0 -n ${project_title}
    ...    -o jsonpath='{.status.containerStatuses[0].ready}'
    ${rc}    ${ready}=    Run And Return Rc And Output    ${probe}
    Should Be Equal As Integers    ${rc}    0    msg=Could not read the workbench pod status: ${ready}
    ${ready_normalized}=    Convert To Lower Case    ${ready}
    Should Be Equal As Strings    ${ready_normalized}    true

Kale Pipelines Suite Teardown
    [Documentation]    If anything in the suite fails, this collects pipeline diagnostics,
    ...    and then it closes the browser and deletes the test project.
    IF    '${SUITE_STATUS}' == 'FAIL'
        Log Pipeline Diagnostics    ${PRJ_TITLE}
    END
    Delete Project Via CLI By Display Name    displayed_name=${PROJECT_TO_DELETE}
    Close All Browsers

Verify Pipelines Integration With Kale Running Candies Pipeline Test     # robocop: off=too-many-calls-in-keyword
    [Documentation]    Creates and starts a workbench using ${img}, opens the candies_sharing Kale sample notebook,
    ...    compiles and runs the pipeline, then verifies the run completes in the dashboard
    [Arguments]    ${img}    ${pipeline_name}    ${workbench_timeout}=1200s
    # version=${NONE} skips the image version dropdown check; not in scope for a pipelines test
    Create Workbench    workbench_title=kale_${img}    workbench_description=Kale test
    ...                 prj_title=${PRJ_TITLE}    image_name=${img}    hardware_profile=default-profile
    ...                 version=${NONE}
    ...                 storage=Persistent  pv_existent=${FALSE}
    ...                 pv_name=${PV_NAME}_${img}  pv_description=${PV_DESCRIPTION}  pv_size=${PV_SIZE}
    ...                 envs=${ENVS_LIST}
    Maybe Patch Workbench With Kale Default Base Image    workbench_title=kale_${img}    project_title=${PRJ_TITLE}
    Start Workbench     workbench_title=kale_${img}    timeout=${workbench_timeout}    project_title=${PRJ_TITLE}
    ${dashboard_window}=    Launch And Access Workbench    workbench_title=kale_${img}
    ${repo_url}=    Get Variable Value    ${GIT_HTTPS_URL}    ${EMPTY}
    IF    '${repo_url}' == '${EMPTY}'
        ${repo_url}=    Set Variable    https://github.com/redhat-rhods-qe/ods-ci-notebooks-main
    ELSE
        ${repo_url}=    Set Variable    ${repo_url}ods-ci-notebooks-main.git
    END
    Clone Git Repository And Open    ${repo_url}    ${KALE_NOTEBOOK_PATH}  # robocop: disable
    ...    workbench_title=kale_${img}    project_title=${PRJ_TITLE}
    # Some images have Kale installed but its JupyterLab extension disabled by default
    Enable Kale Extension    notebook_path=${KALE_NOTEBOOK_PATH}
    ...    workbench_title=kale_${img}    project_title=${PRJ_TITLE}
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
    [Teardown]    Verify Pipelines Integration With Kale Teardown    ${img}

Verify Pipelines Integration With Kale Teardown
    [Documentation]    Closes all browsers and stops the running workbench
    [Arguments]    ${img}
    Close All Browsers
    Launch Data Science Project Main Page
    Open Data Science Project Details Page       project_title=${PRJ_TITLE}    tab_id=workbenches
    # Warn only: an early test failure can leave the workbench missing or never started, and the
    # suite teardown deletes the whole project anyway. A hard failure here would mask the real one.
    Run Keyword And Warn On Failure    Stop Workbench    workbench_title=kale_${img}
