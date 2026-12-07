*** Settings ***
Resource    ../ODH/ODHDashboard/ODHDashboard.robot
Library     String
Library     JupyterLibrary


*** Variables ***
${SIDEBAR_XP}    //div[@id="page-sidebar"]


*** Keywords ***
Navigate To Page
   [Arguments]
   ...    ${menu}
   ...    ${submenu}=${NONE}
   ...    ${subsubmenu}=${NONE}
   ...    ${timeout}=10s
   ${menu}=     Set Variable If     "${menu}" == "Deployed models"      Model Serving    ${menu}
   Wait Until Element Is Visible    ${SIDEBAR_XP}    timeout=${timeout}
   # Match the sidebar entry itself instead of the page text: a collapsed PatternFly 6
   # section is a <button> whose label may not be part of the page body text yet.
   Wait Until Element Is Visible
   ...    ${SIDEBAR_XP}//a[normalize-space(.)="${menu}"]|${SIDEBAR_XP}//button[normalize-space(.)="${menu}"]
   ...    timeout=${timeout}
   IF  "${submenu}" == "${NONE}"    Run Keyword And Return
   ...     Click Menu    ${menu}

   ${is_menu_expanded}=    Menu.Is Menu Expanded  ${menu}
   IF    "${is_menu_expanded}" == "false"    Menu.Click Menu   ${menu}
   # The section header can be clicked twice by accident when the sidebar re-renders,
   # which collapses it again: probe briefly and re-open it if the submenu does not show up.
   ${submenu_xp}=    Set Variable
   ...    ${SIDEBAR_XP}//a[normalize-space(.)="${submenu}"]|${SIDEBAR_XP}//button[normalize-space(.)="${submenu}"]
   ${submenu_visible}=    Run Keyword And Return Status
   ...    Wait Until Element Is Visible    ${submenu_xp}    timeout=5s
   IF    not ${submenu_visible}
       ${is_menu_expanded}=    Menu.Is Menu Expanded  ${menu}
       IF    "${is_menu_expanded}" == "false"    Menu.Click Menu   ${menu}
       Wait Until Element Is Visible    ${submenu_xp}    timeout=${timeout}
   END

   ${is_menu_expanded}=    Menu.Is Menu Expanded  ${submenu}
   IF    "${is_menu_expanded}" == "false"    Menu.Click Menu   ${submenu}

   IF    "${subsubmenu}" != "${NONE}"
       # 3-level navigation: navigate to subsubmenu
       ${subsubmenu_xp}=    Catenate    SEPARATOR=
       ...    ${SIDEBAR_XP}//a[normalize-space(.)="${subsubmenu}"]
       ...    |${SIDEBAR_XP}//button[normalize-space(.)="${subsubmenu}"]
       Wait Until Element Is Visible    ${subsubmenu_xp}    timeout=${timeout}
       Click Menu    ${subsubmenu}
       Run Keyword And Ignore Error    Wait For Dashboard Page Title    ${subsubmenu}
   ELSE
       # 2-level navigation: we're done at submenu level
       Run Keyword And Ignore Error    Wait For Dashboard Page Title    ${submenu}
   END

Click Menu
   [Documentation]    Clicks an entry of the dashboard sidebar.
   ...    Expandable entries are PatternFly 6 buttons that toggle open/closed, so this
   ...    keyword must click at most once: retrying a click collapses the section again.
   ...    A plain Selenium click is tried first, then a JS click as fallback for the
   ...    case where a menu overlay intercepts the pointer event.
   [Arguments]
   ...   ${menu}
   ${menu_xp}=    Set Variable
   ...   ${SIDEBAR_XP}//a[normalize-space(.)="${menu}"]|${SIDEBAR_XP}//button[normalize-space(.)="${menu}"]
   Wait Until Element Is Visible    ${menu_xp}    timeout=15s
   ${clicked}=    Run Keyword And Return Status    Click Element    ${menu_xp}
   IF    not ${clicked}
       ${element}=    Get WebElement    ${menu_xp}
       Execute Javascript    arguments[0].click();    ARGUMENTS    ${element}
   END

Is Menu Expanded
   [Arguments]
   ...   ${menu}
   # Only buttons have aria-expanded attribute, links are not expandable
   ${is_button}=    Run Keyword And Return Status    Page Should Contain Element    ${SIDEBAR_XP}//button[normalize-space(.)="${menu}"]
   IF    ${is_button}
       ${is_menu_expanded}=    Get Element Attribute   ${SIDEBAR_XP}//button[normalize-space(.)="${menu}"]   attribute=aria-expanded
       RETURN    ${is_menu_expanded}
   ELSE
       # Links are not expandable, return "false"
       RETURN    false
   END

Page Should Contain Menu
   [Arguments]  ${menu}
   Page Should Contain Element    ${SIDEBAR_XP}//button[normalize-space(.)="${menu}"]
