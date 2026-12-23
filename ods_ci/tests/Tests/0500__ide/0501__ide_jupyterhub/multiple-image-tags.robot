*** Settings ***
Documentation    Test Suite for the multiple notebook image versions
Resource         ../../../Resources/ODS.robot
Resource         ../../../Resources/Common.robot
Resource         ../../../Resources/CLI/DSCPrerequisites.resource
Resource         ../../../Resources/Page/ODH/JupyterHub/JupyterHubSpawner.robot
Suite Setup      Multiple Image Tags Suite Setup
Suite Teardown   End Web Test
Test Tags       JupyterHub


*** Variables ***
# GPU omitted: jupyter-universal-gpu-notebook currently ships a single tag (e.g. 3.7),
# so the Versions dropdown / N and N-1 assertion does not apply until a previous tag exists.
@{IMAGE_LIST}    jupyter-universal-notebook    code-server-minimal-notebook
# ...    jupyter-universal-gpu-notebook


*** Test Cases ***
Verify All OOTB Images Have Version Dropdowns
    [Documentation]    Verifies all images in ${IMAGE_LIST} have a version dropdown
    ...                with an N and N-1 pick.
    [Tags]    Smoke
    ...       ODS-2125
    FOR    ${image}    IN    @{IMAGE_LIST}
        Verify Version Dropdown Is Present    ${image}
    END


*** Keywords ***
Multiple Image Tags Suite Setup
    [Documentation]    Suite Setup, launches spawner page
    Require DSC Components Ready    workbenches    dashboard
    Begin Web Test
    Launch JupyterHub Spawner From Dashboard
