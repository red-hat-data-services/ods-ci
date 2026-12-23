*** Settings ***
Documentation    TC to verify Pip changes are not permanent
...    after restarting notebook

Resource         ../../../Resources/Page/ODH/JupyterHub/ODHJupyterhub.resource
Resource         ../../../Resources/Common.robot
Resource         ../../../Resources/CLI/DSCPrerequisites.resource
Suite Setup      Test Setup
Suite Teardown   End Web Test
Test Tags       JupyterHub


*** Test Cases ***
Verify pip Changes not permanent
    [Documentation]
    ...   Verify if installed pip changes are permanent
    ...   after stopping and starting notebook

    [Tags]  Tier1
    ...     ODS-909
    Install And Import Package In JupyterLab  paramiko
    Stop JupyterLab Notebook Server
    Capture Page Screenshot
    Fix Spawner Status
    Spawn Notebook With Arguments    image=jupyter-universal-notebook
    Verify Package Is Not Installed In JupyterLab  paramiko
    Capture Page Screenshot


*** Keywords ***
Test Setup
    [Documentation]  Check notebook prerequisites before opening the browser and spawning the workbench.
    Require DSC Components Ready    workbenches    dashboard
    Begin Web Test
    Wait For RHODS Dashboard To Load
    Launch JupyterHub Spawner From Dashboard
    Spawn Notebook With Arguments    image=jupyter-universal-notebook
