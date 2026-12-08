*** Settings ***
Documentation    Tests to verify that ODH in Openshift can be
...              installed from Dashboard
Metadata         Version    0.0.1
Resource         ../../../../Resources/Page/OCPDashboard/OCPDashboard.resource
Resource         ../../../../Resources/Common.robot
Resource         ../../../../Resources/RHOSi.resource
Resource         ../../../../Resources/ODS.robot
Library          SeleniumLibrary
Suite Setup      Installation Suite Setup
Suite Teardown   Installation Suite Teardown


*** Test Cases ***
Can Install ODH Operator
  [Tags]  TBC
  Open OperatorHub
  Install ODH Operator
  ODH Operator Should Be Installed


*** Keywords ***
Installation Suite Setup
  Set Library Search Order    SeleniumLibrary
  RHOSi Setup

Installation Suite Teardown
  Close All Browsers
