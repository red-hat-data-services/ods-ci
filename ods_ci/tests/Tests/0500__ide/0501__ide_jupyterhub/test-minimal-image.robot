*** Settings ***
Resource            ../../../Resources/ODS.robot
Resource            ../../../Resources/Common.robot
Resource            ../../../Resources/Page/ODH/JupyterHub/JupyterHubSpawner.robot
Resource            ../../../Resources/Page/ODH/JupyterHub/JupyterLabLauncher.robot
Library             DebugLibrary
Library             JupyterLibrary
Library             ../../../../libs/Helpers.py

Suite Setup         Begin Web Test
Suite Teardown      End Web Test

Test Tags          Tier1    JupyterHub      OpenDataHub


*** Variables ***


*** Test Cases ***
Open RHODS Dashboard
    Wait For RHODS Dashboard To Load

Can Launch Jupyterhub
    Launch Jupyter From RHODS Dashboard Link

Can Login to Jupyterhub
    Login To Jupyterhub    ${TEST_USER.USERNAME}    ${TEST_USER.PASSWORD}    ${TEST_USER.AUTH_TYPE}
    Verify Service Account Authorization Not Required
    #Wait Until Page Contains Element    xpath://span[@id='jupyterhub-logo']
    Wait Until Page Contains  Start a basic workbench

Can Spawn Notebook
    [Tags]    ODS-901    ODS-903
    Fix Spawner Status
    Spawn Notebook With Arguments    image=minimal-notebook

Can Launch Python3 Smoke Test Notebook
    [Tags]    ODS-905    ODS-907    ODS-913    ODS-914    ODS-915    ODS-916    ODS-917    ODS-918    ODS-919
    ##################################################
    # Manual Notebook Input
    ##################################################
    # Sometimes the kernel is not ready if we run the cell too fast
    Sleep    5
    Run Cell And Check For Errors    !pip install boto3

    Add And Run JupyterLab Code Cell In Active Notebook    import os
    Run Cell And Check Output    print("Hello World!")    Hello World!

    Capture Page Screenshot
    JupyterLab Code Cell Error Output Should Not Be Visible

    ##################################################
    # Git clone repo and run existing notebook
    ##################################################
    Navigate Home (Root folder) In JupyterLab Sidebar File Browser
    Open With JupyterLab Menu    Git    Clone a Repository
    Wait Until Page Contains    Clone a repo    timeout=30
    Input Text    //div[.="Clone a repo"]/../div[contains(@class, "jp-Dialog-body")]//input
    ...    https://github.com/lugi0/minimal-nb-image-test
    Click Element    xpath://button[.="Clone"]
    Sleep    1
    Open With JupyterLab Menu    File    Open from Path…
    Wait Until Page Contains    Open Path    timeout=30
    Input Text    xpath=//input[@placeholder="/path/relative/to/jlab/root"]    minimal-nb-image-test/minimal-nb.ipynb
    Click Element    xpath://div[.="Open"]

    Wait Until minimal-nb.ipynb JupyterLab Tab Is Selected
    Close Other JupyterLab Tabs

    Open With JupyterLab Menu    Run    Run All Cells
    Wait Until JupyterLab Code Cell Is Not Active    timeout=300
    JupyterLab Code Cell Error Output Should Not Be Visible
    Scroll At The End Of The Notebook
    Wait Until Keyword Succeeds    10s    500ms    Final Notebook Scores Should Match

Verify Tensorflow Can Be Installed In The Minimal Python Image Via Pip
    [Documentation]    Verify Tensorflow Can Be Installed In The Minimal Python image via pip
    [Tags]    ODS-555    ODS-908    ODS-535
    Open New Notebook
    Close Other JupyterLab Tabs
    Add And Run JupyterLab Code Cell In Active Notebook    !pip install tensorflow~=2.16.0 --progress-bar off
    Wait Until JupyterLab Code Cell Is Not Active
    ${version} =    Verify Installed Library Version    tensorflow    2.16
    Add And Run JupyterLab Code Cell In Active Notebook    !pip install --upgrade tensorflow --progress-bar off
    Wait Until JupyterLab Code Cell Is Not Active
    ${updated_version} =  Run Cell And Get Output  !pip show tensorflow | grep Version: | awk '{split($0,a); print a[2]}' | awk '{split($0,b,"."); printf "%s.%s", b[1], b[2]}'
    ${res} =      GT    ${updated_version}.0    ${version}[1].0
    IF   not ${res}    Fail
    [Teardown]    Clean Up Server

Verify Jupyterlab Server Pods Are Spawned In A Custom Namespace
    [Documentation]    Verifies that jupyterlab server pods are spawned in a custom namespace (${NOTEBOOKS_NAMESPACE})
    [Tags]    ODS-320
    ${pod_name} =    Get User Notebook Pod Name    ${TEST_USER.USERNAME}
    Verify Operator Pod Status    namespace=${NOTEBOOKS_NAMESPACE}    label_selector=statefulset.kubernetes.io/pod-name=${pod_name}
    ...    expected_status=Running


*** Keywords ***
Final Notebook Scores Should Match
    [Documentation]    Checks the final output numerically so float display differences do not fail the smoke test.
    ${output} =    Get Text    (//div[contains(@class,"jp-OutputArea-output")])[last()]
    # NumPy scalars may be displayed as np.float64(number) instead of plain numbers.
    ${normalized} =    Evaluate    re.sub(r"np[.]float64[(]([^()]+)[)]", lambda match: match[1], $output)    modules=re
    ${scores} =    Evaluate    ast.literal_eval($normalized)    modules=ast
    ${expected} =    Evaluate    [0.40201256371442895, 0.8875, 0.846875, 0.875, 0.896875, 0.9116818405511811]
    Should Be True    isinstance($scores, list)    Expected a list of scores, got: ${output}
    Length Should Be    ${scores}    6
    FOR    ${actual}    ${target}    IN ZIP    ${scores}    ${expected}
        ${matches} =    Evaluate    type($actual) in (int, float) and math.isclose($actual, $target, abs_tol=1e-12, rel_tol=0)
        ...    modules=math
        Should Be True    ${matches}    Expected score ${target} within 1e-12, got ${actual}. Full output: ${output}
    END
