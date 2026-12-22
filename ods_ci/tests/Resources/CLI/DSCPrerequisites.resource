*** Settings ***
Documentation    Read-only DSC component prerequisites for IDE integration tests.
Library          Collections
Library          Process


*** Variables ***
${DSC_NAME}    default-dsc
&{DSC_PREREQUISITE_READINESS_CONDITIONS}    aipipelines=AIPipelinesReady
...    workbenches=WorkbenchesReady    dashboard=DashboardReady


*** Keywords ***
Require DSC Components Ready
    [Documentation]    Fail fast for missing or disabled components, then wait for the requested components to be ready.
    [Arguments]    @{required_components}    ${dsc_name}=${DSC_NAME}    ${timeout}=2 min
    Require DSC Components Managed    @{required_components}    dsc_name=${dsc_name}
    Wait Until Keyword Succeeds    ${timeout}    5 s
    ...    Verify DSC Component Readiness    ${dsc_name}    @{required_components}

Require DSC Components Managed
    [Documentation]    Require Managed state without waiting for the component health that a test may be verifying.
    [Arguments]    @{required_components}    ${dsc_name}=${DSC_NAME}
    Should Not Be Empty    ${required_components}    msg=Specify at least one required DSC component.
    ${dsc}=    Read Prerequisite DSC    ${dsc_name}
    Verify DSC Component Management States    ${dsc}    @{required_components}

Read Prerequisite DSC
    [Documentation]    Fetch the live cluster-scoped DataScienceCluster without changing it.
    [Arguments]    ${dsc_name}
    ${result}=    Run Process    oc    get    datasciencecluster.datasciencecluster.opendatahub.io    ${dsc_name}
    ...    -o    json    --request-timeout\=10s
    IF    $result.rc != 0
        Fail    Cannot read DataScienceCluster ${dsc_name}: ${result.stderr}
    END
    RETURN    ${{json.loads($result.stdout)}}

Verify DSC Component Management States
    [Documentation]    Check the live management states, including the nested standard dashboard in DSC v3.
    [Arguments]    ${dsc}    @{required_components}
    ${components}=    Evaluate    $dsc.get('spec', {}).get('components', {})
    FOR    ${component}    IN    @{required_components}
        ${config}=    Evaluate    $components.get($component, {})
        IF    $component == 'dashboard'
            ${config}=    Evaluate    $config.get('standard', $config)
        END
        ${state}=    Evaluate    $config.get('managementState') or '<unset>'
        IF    $state != 'Managed'
            Fail    DataScienceCluster ${dsc}[metadata][name]: ${component} is ${state}; expected Managed.
        END
    END

Verify DSC Component Readiness
    [Documentation]    Report the latest DSC readiness status, reason, and message for each unready component.
    [Arguments]    ${dsc_name}    @{required_components}
    ${dsc}=    Read Prerequisite DSC    ${dsc_name}
    Verify DSC Component Management States    ${dsc}    @{required_components}
    ${conditions}=    Evaluate    {c['type']: c for c in $dsc.get('status', {}).get('conditions', [])}
    @{unready}=    Create List
    FOR    ${component}    IN    @{required_components}
        ${detail}=    Get DSC Component Readiness Error    ${component}    ${conditions}
        IF    $detail    Append To List    ${unready}    ${detail}
    END
    IF    $unready
        ${details}=    Catenate    SEPARATOR=\n    @{unready}
        Fail    DataScienceCluster ${dsc_name} has unready required components:\n${details}
    END

Get DSC Component Readiness Error
    [Documentation]    Return a diagnostic for a false, unknown, or missing condition, or None if ready.
    [Arguments]    ${component}    ${conditions}
    ${type}=    Set Variable    ${DSC_PREREQUISITE_READINESS_CONDITIONS}[${component}]
    ${condition}=    Evaluate    $conditions.get($type)
    IF    $condition is None    RETURN    ${type}: condition missing
    IF    $condition.get('status') == 'True'    RETURN    ${NONE}
    ${status}=    Evaluate    $condition.get('status') or '<unset>'
    ${reason}=    Evaluate    $condition.get('reason') or '<none>'
    ${message}=    Evaluate    $condition.get('message') or '<none>'
    RETURN    ${type}=${status} (reason: ${reason}; message: ${message})
