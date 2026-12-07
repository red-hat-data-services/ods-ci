*** Settings ***
Library         OpenShiftLibrary
Resource        ../../LoginPage.robot
Resource        ../../ODH/JupyterHub/LoginJupyterHub.robot
Resource        ../../../ODS.robot


*** Variables ***
${TOLERATION_CHECKBOX}=    //input[@id="tolerations-enabled-checkbox"]
${GROUP_BTN_XP}=    //button[@aria-label="Clear input value"]
${SINGLE_MODE_SERVING_CHECK_BOX}=   //input[@id="single-model-serving-platform-enabled-checkbox"]
${MULTI_MODEL_SERVING_CHECK_BOX}=   //input[@id="multi-model-serving-platform-enabled-checkbox"]
${CUSTOM_EMPTY_GROUP}=    empty-group
${ADMIN_GROUPS_SECTION}=    //div[@data-testid="data-science-administrator-groups"]
${USER_GROUPS_SECTION}=    //div[@data-testid="data-science-user-groups"]
${GROUP_SETTINGS_TABLE}=    //table[starts-with(@data-testid, "group-settings-table")]
${ADD_GROUP_BUTTON}=    //button[@data-testid="add-group-button"]
# RHOAI 3.5 renders an inline typeahead per group section instead of a multi-select.
# Groups are persisted immediately via a per-row "save-new-group-button".
${GROUP_TYPEAHEAD_TOGGLE}=    //button[@aria-label="Typeahead menu toggle"]
${GROUP_TYPEAHEAD_FILTER}=    //input[@aria-label="Type to filter"]
${SAVE_NEW_GROUP_BUTTON}=    //button[@data-testid="save-new-group-button"]
${REMOVE_GROUP_MODAL}=    //div[@data-testid="remove-group-modal"]
${MODAL_REMOVE_BUTTON}=    //button[@data-testid="modal-remove-button"]
${SAVE_BUTTON}=    //button[contains(., "Save changes")]

*** Keywords ***
Dismiss Whats New Modal If Present
    [Documentation]    Closes the "What's new in OpenShift AI" tour modal if it is shown.
    ...   The modal is portalled over the page and its bullseye overlay intercepts clicks
    ...   aimed at the group tables, so it has to be dismissed before interacting.
    ${skip}=    Set Variable    //button[@data-testid="whats-new-skip-tour"]
    ${visible}=    Run Keyword And Return Status
    ...    Wait Until Element Is Visible    xpath:${skip}    timeout=2s
    IF    ${visible}
        Run Keyword And Ignore Error    Click Element    xpath:${skip}
        Run Keyword And Ignore Error    Wait Until Element Is Not Visible    xpath:${skip}    timeout=10s
    END

Click Element Via Javascript
    [Documentation]  Waits for ${locator} to be visible and triggers a DOM click on it.
    ...   Used where PatternFly 6 portals or backdrop overlays intercept pointer events.
    [Arguments]    ${locator}    ${timeout}=10s
    Wait Until Element Is Visible    ${locator}    timeout=${timeout}
    ${element}=    Get WebElement    ${locator}
    Execute Javascript    arguments[0].click();    ARGUMENTS    ${element}

Open Group Typeahead And Select Candidate
    [Documentation]  Opens the inline group typeahead in ${section}, filters for ${group},
    ...   and clicks the matching candidate from the portalled PatternFly 6 menu.
    [Arguments]    ${section}    ${group}
    Click Element Via Javascript    ${section}${ADD_GROUP_BUTTON}    timeout=30s
    Wait Until Element Is Visible    ${section}${GROUP_TYPEAHEAD_TOGGLE}    timeout=10s
    ${toggle_expanded}=    Get Element Attribute    ${section}${GROUP_TYPEAHEAD_TOGGLE}    aria-expanded
    IF    $toggle_expanded != "true"    Click Element Via Javascript    ${section}${GROUP_TYPEAHEAD_TOGGLE}
    Wait Until Element Is Visible    ${section}${GROUP_TYPEAHEAD_FILTER}    timeout=10s
    Input Text    ${section}${GROUP_TYPEAHEAD_FILTER}    ${group}
    # PatternFly 6 portals the menu to document.body; candidates are BUTTON.pf-v6-c-menu__item.
    ${option_xp}=    Catenate    SEPARATOR=
    ...    //*[contains(@class, "pf-v6-c-menu__item")]
    ...    [normalize-space(.)="${group}" or normalize-space(.)='Create "${group}"'
    ...    ${SPACE}or normalize-space(.)='Select "${group}"']
    Click Element Via Javascript    ${option_xp}

Add Group To User Management Section
    [Documentation]  Add a single OpenShift group to either the administrator or the user
    ...   groups section of Settings > User management.
    [Arguments]    ${section}    ${group}    ${dismiss_modal}=${TRUE}
    Wait Until Element Is Visible    ${section}${ADD_GROUP_BUTTON}    timeout=30s
    IF    ${dismiss_modal}    Dismiss Whats New Modal If Present
    ${already_listed}=    Run Keyword And Return Status    Wait Until Element Is Visible
    ...    ${section}${GROUP_SETTINGS_TABLE}//td[normalize-space(.)="${group}"]    timeout=3s
    IF    ${already_listed}    RETURN
    Open Group Typeahead And Select Candidate    ${section}    ${group}
    Wait Until Element Is Enabled    ${section}${SAVE_NEW_GROUP_BUTTON}    timeout=10s
    Click Element Via Javascript    ${section}${SAVE_NEW_GROUP_BUTTON}
    Wait Until Element Is Visible
    ...    ${section}${GROUP_SETTINGS_TABLE}//td[normalize-space(.)="${group}"]    timeout=30s

Add OpenShift Groups To Data Science Administrators
    [Documentation]  Add OpenShift Groups to Data Science administrators From RHODS Dashboard
    [Arguments]     @{admin_groups}
    Wait Until Element Is Visible    ${ADMIN_GROUPS_SECTION}${ADD_GROUP_BUTTON}    timeout=30s
    Dismiss Whats New Modal If Present
    FOR    ${group}    IN    @{admin_groups}
        Add Group To User Management Section    ${ADMIN_GROUPS_SECTION}    ${group}    dismiss_modal=${FALSE}
    END

Add OpenShift Groups To Data Science User Groups
    [Documentation]  Add OpenShift Groups to Data Science User From RHODS Dashboard
    [Arguments]     @{user_groups}
    Wait Until Element Is Visible    ${USER_GROUPS_SECTION}${ADD_GROUP_BUTTON}    timeout=30s
    Dismiss Whats New Modal If Present
    FOR    ${group}    IN    @{user_groups}
        Add Group To User Management Section    ${USER_GROUPS_SECTION}    ${group}    dismiss_modal=${FALSE}
    END

Launch Dashboard And Check User Management Option Is Available For The User
    [Documentation]  Login To Dashboard And Check User Management Option Availablity.
    ...   For Non-Admin Users The 'Menu > Settings' Should Be Unavailable (${FALSE}).
    [Arguments]    ${username}  ${password}  ${auth_type}  ${settings_should_be}=${TRUE}
    Launch Dashboard    ocp_user_name=${username}  ocp_user_pw=${password}  ocp_user_auth_type=${auth_type}
    ...    dashboard_url=${ODH_DASHBOARD_URL}  browser=${BROWSER.NAME}  browser_options=${BROWSER.OPTIONS}
    Verify Service Account Authorization Not Required
    IF    ${settings_should_be}
        # The "What's new" tour modal is already up when the dashboard lands and its
        # overlay intercepts pointer events, so it must be dismissed before navigating.
        Dismiss Whats New Modal If Present
        # Wait up to 2 minutes as a workaround for bug RHOAIENG-11116
        Menu.Navigate To Page    Settings    User management    timeout=2m
        Wait Until Element Is Visible    ${ADMIN_GROUPS_SECTION}${ADD_GROUP_BUTTON}    timeout=10s
        Wait Until Element Is Visible    ${USER_GROUPS_SECTION}${ADD_GROUP_BUTTON}    timeout=10s
        # The modal can also be raised again after the SPA route change.
        Dismiss Whats New Modal If Present
    ELSE
        Verify Cluster Settings Is Not Available
    END

Confirm Group Removal Modal If Present
    [Documentation]  Confirms the "Remove group?" ContentModal (data-testid="remove-group-modal")
    ...   that RHOAI 3.5 opens when a row's remove button is clicked.
    ${modal_open}=    Run Keyword And Return Status
    ...    Wait Until Element Is Visible    ${REMOVE_GROUP_MODAL}    timeout=5s
    IF    ${modal_open}
        Click Element Via Javascript    ${MODAL_REMOVE_BUTTON}
        Wait Until Element Is Not Visible    ${REMOVE_GROUP_MODAL}    timeout=30s
    END

Click Remove Button And Confirm Disappearance
    [Documentation]  Clicks a row's remove button, confirms the removal modal, and waits
    ...   for the row button to disappear from the table.
    [Arguments]    ${remove_button}
    Click Element Via Javascript    ${remove_button}
    Confirm Group Removal Modal If Present
    Wait Until Page Does Not Contain Element    ${remove_button}    timeout=30s

Remove Group From User Management Section
    [Documentation]  Remove a single group from a Settings > User management section.
    ...   RHOAI 3.5 lists groups in a table row with a per-row remove button whose
    ...   data-testid is "remove-group-button <group>" and opens a confirmation modal.
    [Arguments]    ${section}    ${group}    ${dismiss_modal}=${TRUE}
    Wait Until Element Is Visible    ${section}    timeout=30s
    IF    ${dismiss_modal}    Dismiss Whats New Modal If Present
    ${remove_button}=    Set Variable
    ...    ${section}//button[@data-testid="remove-group-button ${group}"]
    ${listed}=    Run Keyword And Return Status
    ...    Wait Until Element Is Visible    ${remove_button}    timeout=5s
    IF    not ${listed}    RETURN
    ${aria_disabled}=    Get Element Attribute    ${remove_button}    aria-disabled
    IF    $aria_disabled == "true"    RETURN
    Click Remove Button And Confirm Disappearance    ${remove_button}

Remove OpenShift Groups From Data Science User Groups
    [Documentation]   Remove OpenShift Groups From Data Science User Groups From Dashboard
    [Arguments]   @{user_groups}
    Wait Until Element Is Visible    ${USER_GROUPS_SECTION}    timeout=30s
    Dismiss Whats New Modal If Present
    FOR    ${group}    IN    @{user_groups}
        Remove Group From User Management Section    ${USER_GROUPS_SECTION}    ${group}    dismiss_modal=${FALSE}
    END

Remove OpenShift Groups From Data Science Administrator Groups
    [Documentation]  Remove OpenShift Groups From Data Science Administrator Groups From Dashboard
    [Arguments]     @{admin_groups}
    Wait Until Element Is Visible    ${ADMIN_GROUPS_SECTION}    timeout=30s
    Dismiss Whats New Modal If Present
    FOR    ${group}    IN    @{admin_groups}
        Remove Group From User Management Section    ${ADMIN_GROUPS_SECTION}    ${group}    dismiss_modal=${FALSE}
    END

Get Removable Group Names In Section
    [Documentation]  Returns the group names for all enabled remove buttons in ${section}.
    ...   Extracting names before mutating the DOM avoids StaleElementReferenceException
    ...   when multiple rows are removed in sequence.
    [Arguments]    ${section}
    @{buttons}=    Get WebElements
    ...    ${section}//button[starts-with(@data-testid, "remove-group-button") and not(@aria-disabled="true")]
    @{groups}=    Create List    # robocop: disable:replace-create-with-var
    FOR    ${btn}    IN    @{buttons}
        ${testid}=    Get Element Attribute    ${btn}    data-testid
        ${group}=    Evaluate    $testid.removeprefix("remove-group-button ")
        Append To List    ${groups}    ${group}
    END
    RETURN    @{groups}

Prune Extra Groups From User Management Section
    [Documentation]  Removes every removable group in ${section} that is not in @{keep_groups}.
    ...   Call after adding @{keep_groups} so any previously-sole custom group is no longer
    ...   protected by RHOAI 3.5's minimum-one-group rule.
    [Arguments]    ${section}    @{keep_groups}
    Wait Until Element Is Visible    ${section}    timeout=30s
    Dismiss Whats New Modal If Present
    @{removable}=    Get Removable Group Names In Section    ${section}
    FOR    ${group}    IN    @{removable}
        IF    $group not in $keep_groups
            Remove Group From User Management Section    ${section}    ${group}    dismiss_modal=${FALSE}
        END
    END

Save Changes In User Management Setting
    [Documentation]  Save User Management Settings In Dashboard.
    ...   RHOAI 3.5 persists every group change immediately through the per-row
    ...   "Save group" button, so the page level "Save changes" button no longer exists.
    ...   Kept as a no-op so existing callers and test cases keep working unchanged.
    [Arguments]    ${timeout}=3s
    Log    No global Save button on Settings > User management in RHOAI 3.5; changes apply immediately
    ...    console=False
    # Give the operator a moment to reconcile, mirroring the waiting the old button implied.
    Sleep    ${timeout}

Auth CR Should Have Admin Groups
    [Documentation]  Verify the Auth CR lists exactly '@{admin_groups}' as adminGroups.
    ...   Since RHOAI 3.5 the administrator/user groups live in the cluster wide "auth"
    ...   object (services.platform.opendatahub.io/v1alpha1 Auth) as proper lists, and
    ...   "OdhDashboardConfig.spec.groupsConfig" is frozen: it rejects any write with
    ...   "Can no longer modify group configurations here, see the Auth resource instead".
    [Arguments]    @{admin_groups}
    Wait Until Keyword Succeeds    15s    2s
    ...    Verify Auth CR Groups Field    adminGroups    @{admin_groups}

Auth CR Should Have Allowed Groups
    [Documentation]  Verify the Auth CR lists exactly '@{allowed_groups}' as allowedGroups.
    ...   See "Auth CR Should Have Admin Groups" for why the Auth CR is used.
    [Arguments]    @{allowed_groups}
    Wait Until Keyword Succeeds    15s    2s
    ...    Verify Auth CR Groups Field    allowedGroups    @{allowed_groups}

Verify Auth CR Groups Field
    [Documentation]  Helper to fetch the Auth CR and compare ${field} against @{expected_groups},
    ...   tolerating an omitted or null field when the list is empty.
    [Arguments]    ${field}    @{expected_groups}
    ${auth}=    Oc Get    kind=Auth    api_version=services.platform.opendatahub.io/v1alpha1
    ...    field_selector=metadata.name=auth
    Should Not Be Empty    ${auth}    msg=Auth CR not found
    @{actual}=    Evaluate    ($auth[0].get("spec") or {}).get($field) or []
    Lists Should Be Equal    ${expected_groups}    ${actual}    ignore_order=True

AdminGroups In OdhDashboardConfig CRD Should Be
    [Documentation]  Deprecated alias kept for existing callers; verifies adminGroups in the Auth CR.
    [Arguments]  @{UIadminGroupsList}
    Auth CR Should Have Admin Groups    @{UIadminGroupsList}

AllowedGroups In OdhDashboardConfig CRD Should Be
    [Documentation]  Deprecated alias kept for existing callers; verifies allowedGroups in the Auth CR.
    [Arguments]   @{UIallowedGroupList}
    Auth CR Should Have Allowed Groups    @{UIallowedGroupList}

Clear User Management Settings
    [Documentation]  Clear all administrator and user groups from User Management Settings.
    ...   RHOAI 3.5 exposes one remove button per listed group rather than a shared
    ...   "Clear input value" button, and every removal is confirmed via modal.
    Wait Until Element Is Visible    ${ADMIN_GROUPS_SECTION}    timeout=30s
    Dismiss Whats New Modal If Present
    FOR    ${section}    IN    ${ADMIN_GROUPS_SECTION}    ${USER_GROUPS_SECTION}
        Clear Removable Groups In Section    ${section}
    END

Clear Removable Groups In Section
    [Documentation]    Removes every group in a User management section whose remove button
    ...   is actually enabled, removing from the bottom up ([-1]) so that default groups
    ...   at the top of the table (e.g. rhods-admins, system:authenticated) are kept as
    ...   the protected last remaining group rather than an extra group added below them.
    [Arguments]    ${section}
    ${enabled_remove}=    Set Variable
    ...    ${section}//button[starts-with(@data-testid, "remove-group-button") and not(@aria-disabled="true")]
    ${remaining}=    Get Element Count    ${enabled_remove}
    WHILE    ${remaining} > 0    limit=25
    ...    on_limit_message=Could not clear removable groups in ${section}
        @{remove_buttons}=    Get WebElements    ${enabled_remove}
        ${testid}=    Get Element Attribute    ${remove_buttons}[-1]    data-testid
        Click Remove Button And Confirm Disappearance
        ...    ${section}//button[@data-testid="${testid}"]
        ${remaining}=    Get Element Count    ${enabled_remove}
    END

Set Pod Toleration Via UI
    [Documentation]    Sets toleration using admin UI
    [Arguments]    ${toleration}
    Scroll Element Into View    ${TOLERATION_CHECKBOX}
    Wait Until Page Contains Element    xpath:${TOLERATION_CHECKBOX}
    Sleep  2s
    ${selected} =    Run Keyword And Return Status    Checkbox Should Be Selected    xpath:${TOLERATION_CHECKBOX}
    IF  not ${selected}
        Click Element    xpath:${TOLERATION_CHECKBOX}
    END
    Wait Until Element Is Enabled    xpath://input[@id="toleration-key-input"]
    Input Text    xpath://input[@id="toleration-key-input"]    ${toleration}

Disable Pod Toleration Via UI
    [Documentation]    Disable toleration using admin UI
    Wait Until Page Contains Element    xpath:${TOLERATION_CHECKBOX}
    Sleep  2s
    ${selected} =    Run Keyword And Return Status    Checkbox Should Be Selected    xpath:${TOLERATION_CHECKBOX}
    IF  ${selected}
        Click Element    xpath:${TOLERATION_CHECKBOX}
    END
    Element Should Be Disabled    xpath://input[@id="toleration-key-input"]

Save Changes In Cluster Settings
    [Documentation]    Clicks on the "Save changes" button in Cluster settings and
    ...    waits until "Cluster settings changes saved" is shown
    Press Keys    None    ESC
    Scroll Element Into View    ${SAVE_BUTTON}
    ${button_enabled}=    Run Keyword And Return Status
    ...    Wait Until Element Is Enabled    ${SAVE_BUTTON}
    IF    ${button_enabled}    Click Button    ${SAVE_BUTTON}
    # New setting applies after a few seconds, empirically >15s.
    # Sleep here to make sure it is applied.
    Sleep  30s

Settings Page Should Be Unavailable
    [Documentation]    Wait up to ${timeout} for the Setting Page to become Unavailable (for non-Admin RHOAI users)
    [Arguments]    ${timeout}=30s
    ${setting_disapeared}=    Set Variable    ${FALSE}
    WHILE   not ${setting_disapeared}    limit=${timeout}
    ...    on_limit_message=Timeout exceeded waiting for Setting Page to become Unavailable
        Reload Page
        Sleep   5s
        ${setting_disapeared}=    Run Keyword And Return Status
        ...    Page Should Contain Element    //div[@data-testid="not-found-page-title"]
    END

Enable "Usage Data Collection"
    [Documentation]    Once in Settings > Cluster settings, enables "Usage Data Collection"
    ${is_data_collection_enabled}=    Run Keyword And Return Status    Checkbox Should Be Selected
    ...    ${USAGE_DATA_COLLECTION_XP}
    Set Test Variable    ${is_data_collection_enabled}    #robocop:disable
    IF    ${is_data_collection_enabled}==False
        Select Checkbox    ${USAGE_DATA_COLLECTION_XP}
        Save Changes In Cluster Settings
    END

Disable "Usage Data Collection"
    [Documentation]    Once in Settings > Cluster settings, disables "Usage Data Collection"
    ${is_data_collection_enabled}=    Run Keyword And Return Status    Checkbox Should Be Selected
    ...    ${USAGE_DATA_COLLECTION_XP}
    Set Test Variable    ${is_data_collection_enabled}    #robocop:disable
    IF    ${is_data_collection_enabled}==True
        Unselect Checkbox    ${USAGE_DATA_COLLECTION_XP}
        Save Changes In Cluster Settings
    END

Set PVC Value In RHODS Dashboard
    [Documentation]    Change the default value for PVC
    ...    only whole number is selected
    [Arguments]    ${size}
    Menu.Navigate To Page    Settings    Cluster settings
    Wait Until Page Contains Element  xpath://input[@id="pvc-size-input"]  timeout=30
    Input Text    //input[@id="pvc-size-input"]    ${size}
    Save Changes In Cluster Settings

Restore PVC Value To Default Size
    [Documentation]    Set the PVC value to default
    ...    value i.e., 20Gi
    Menu.Navigate To Page    Settings    Cluster settings
    Wait Until Page Contains Element  xpath://input[@id="pvc-size-input"]  timeout=30
    Click Button    Restore Default
    Save Changes In Cluster Settings

Set Notebook Culler Timeout
    [Documentation]    Modifies the notebook culler timeout using the dashboard UI setting it to ${new_timeout} seconds
    [Arguments]    ${new_timeout}
    ${hours}  ${minutes} =  Convert To Hours And Minutes  ${new_timeout}
    Sleep  5
    ${disabled_field} =  Run Keyword And Return Status    Page Should Contain Element
    ...    xpath://input[@id="hour-input"][@disabled=""]
    IF  ${disabled_field}==True
        Click Element  xpath://input[@id="culler-timeout-limited"]
    END
    Input Text  //input[@id="hour-input"]  ${hours}
    Input Text  //input[@id="minute-input"]  ${minutes}
    Sleep  0.5s
    ${changed_setting} =  Run Keyword And Return Status    Page Should Contain Element
    ...    xpath://button[@data-testid="submit-cluster-settings" and not(contains(@class, 'disabled'))]
    IF  ${changed_setting}==True
        Save Changes In Cluster Settings
    END

Disable Notebook Culler
    [Documentation]    Disables the culler (i.e. sets the default timeout of 1 year)
    Open Dashboard Settings    settings_page=Cluster settings
    Sleep  5
    ${disabled_field} =  Run Keyword And Return Status  Page Should Contain Element
    ...    xpath://input[@id="hour-input"][@disabled=""]
    IF  ${disabled_field}==False
        Click Element  xpath://input[@id="culler-timeout-unlimited"]
        Save Changes In Cluster Settings
    END

Modify Notebook Culler Timeout
    [Documentation]    Modifies the culler timeout via UI
    [Arguments]    ${new_timeout}
    Open Dashboard Settings    settings_page=Cluster settings
    Set Notebook Culler Timeout  ${new_timeout}
    Sleep  10s  msg=Give time for rollout

Open Dashboard Settings
    [Documentation]    Opens the RHODS dashboard and navigates to the Cluster settings page
    [Arguments]    ${settings_page}
    Launch Dashboard    ${TEST_USER.USERNAME}    ${TEST_USER.PASSWORD}    ${TEST_USER.AUTH_TYPE}
    ...    ${ODH_DASHBOARD_URL}    ${BROWSER.NAME}    ${BROWSER.OPTIONS}
    Sleep  1s
    ${settings_hidden} =  Run Keyword And Return Status  Page Should Contain Element
    ...    xpath://button[string()="Settings"]/../section[@hidden]
    IF  ${settings_hidden}==True
        Click Element  xpath://button[string()="Settings"]
    END
    Click Element  xpath://a[.="${settings_page}"]
    IF    "${settings_page}" == "Workbench images"
        ${exp_page_title}=    Set Variable    Workbench images
    ELSE IF     "${settings_page}" == "Cluster settings"
        ${exp_page_title}=    Set Variable    Cluster settings
    ELSE IF     "${settings_page}" == "Serving runtimes"
        ${exp_page_title}=    Set Variable    Serving runtimes
    ELSE IF     "${settings_page}" == "User management"
        ${exp_page_title}=    Set Variable    User management
    END
    Wait For RHODS Dashboard To Load    expected_page=${exp_page_title}
    ...    wait_for_cards=${FALSE}

Get Checkbox State Of Multi Model Serving Platforms
    [Documentation]    Checks if  Multi model serving platform is enabled/checked in Cluster setting
    ${is_checked}=  Run Keyword And Return Status  Checkbox Should Be Selected  ${MULTI_MODEL_SERVING_CHECK_BOX}
    RETURN  ${is_checked}

Get Checkbox State Of Single Model Serving Platforms
    [Documentation]    Checks if  Single model serving platform is enabled/checked in Cluster setting
    ${is_checked}=  Run Keyword And Return Status  Checkbox Should Be Selected  ${SINGLE_MODE_SERVING_CHECK_BOX}
    RETURN  ${is_checked}

Select CheckBox Single Model Serving Platforms
    [Documentation]    Enables Single model serving platform
    Select Checkbox   ${SINGLE_MODE_SERVING_CHECK_BOX}


Select CheckBox Multi Model Serving Platforms
    [Documentation]    Enables Multi Modelserving platforms
    Select Checkbox   ${MULTI_MODEL_SERVING_CHECK_BOX}

Deselect CheckBox Single Model Serving Platforms
    [Documentation]    Disable checkbox Single Modelserving platforms
    Unselect Checkbox   ${SINGLE_MODE_SERVING_CHECK_BOX}

Deselect CheckBox Multi Model Serving Platforms
    [Documentation]    Disable checkbox Multi Modelserving platforms
    Unselect Checkbox   ${MULTI_MODEL_SERVING_CHECK_BOX}

Select Both Model Serving Platforms
    [Documentation]    Enables Multi Modeland Single Modelserving platforms
    Select CheckBox Single Model Serving Platforms
    Select CheckBox Multi Model Serving Platforms

Deselect Both Model Serving Platforms
    [Documentation]    Disbale Multi Modeland Single Modelserving platforms
    Deselect CheckBox Single Model Serving Platforms
    Deselect CheckBox Multi Model Serving Platforms


Check IF Single Model Serving Is Disabled From DSC And Cluster Setting
    [Documentation]    Check single model should be disabled from DSC and dashboard
    Component Should Not Be Enabled  kserve
    ${status}=   Get Checkbox State Of Single Model Serving Platforms
    Should Be Equal As Strings   ${status}   ${FALSE}
    Element Should Be Disabled    ${SINGLE_MODE_SERVING_CHECK_BOX}


Check IF Single Model Serving Is Enabled From DSC And Cluster Setting
    [Documentation]    Check single model should be enabled from DSC and dashboard
    Component Should Be Enabled  kserve
    ${status}=   Get Checkbox State Of Single Model Serving Platforms
    Should Be Equal As Strings   ${status}   ${TRUE}
    Element Should Be Enabled    ${SINGLE_MODE_SERVING_CHECK_BOX}

Set RHODS Admins Group Empty Group
    [Documentation]     Sets the "adminGroups" field in "odh-dashboard-config" ConfigMap
    ...                 to the given empty group (i.e., with no users)
    Set Access Groups Settings    admins_group=${CUSTOM_EMPTY_GROUP}
    ...    users_group=${STANDARD_SYSTEM_GROUP}

Set RHODS Admins Group To system:authenticated    # robocop:disable
    [Documentation]    Sets the "adminGroups" field in "odh-dashboard-config" ConfigMap
    ...    to the system:authenticated group
    Set Access Groups Settings    admins_group=system:authenticated
    ...    users_group=${STANDARD_SYSTEM_GROUP}

Set RHODS Admins Group To Inexistent Group
    [Documentation]    Sets the "adminGroups" field in "odh-dashboard-config" ConfigMap
    ...    to the given inexistent group
    Set Access Groups Settings    admins_group=${CUSTOM_INEXISTENT_GROUP}
    ...    users_group=${STANDARD_SYSTEM_GROUP}

Set RHODS Users Group Empty Group
    [Documentation]    Sets the "allowedGroups" field in "odh-dashboard-config" ConfigMap
    ...    to the given empty group (i.e., with no users)
    Set Access Groups Settings    admins_group=${STANDARD_ADMINS_GROUP}
    ...    users_group=${CUSTOM_EMPTY_GROUP}

Set RHODS Users Group To rhods-users    # robocop:disable
    [Documentation]    Sets the "allowedGroups" field in "odh-dashboard-config" ConfigMap
    ...    to the rhods-users group
    Set Access Groups Settings    admins_group=${STANDARD_ADMINS_GROUP}
    ...    users_group=${STANDARD_USERS_GROUP}

Set RHODS Users Group To Inexistent Group
    [Documentation]    Sets the "allowedGroups" field in "odh-dashboard-config" ConfigMap
    ...    to the given inexistent group
    Set Access Groups Settings    admins_group=${STANDARD_ADMINS_GROUP}
    ...    users_group=${CUSTOM_INEXISTENT_GROUP}
    ${true_status}=  BuiltIn.Convert To Boolean    True
    Should Be Equal    ${status}  ${true_status}
    Element Should Be Enabled    ${MULTI_MODEL_SERVING_CHECK_BOX}
