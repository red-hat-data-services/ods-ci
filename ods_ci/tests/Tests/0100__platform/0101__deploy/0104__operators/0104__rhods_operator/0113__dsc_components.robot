*** Settings ***
Documentation       Test Cases to verify DSC Distributed Workloads Components

Library             Collections
Resource            ../../../../../Resources/OCP.resource
Resource            ../../../../../Resources/ODS.robot
Resource            ../../../../../../tasks/Resources/RHODS_OLM/install/oc_install.robot
Resource            ../../../../../Resources/Page/Components/Components.resource

Suite Setup         Suite Setup


*** Variables ***
${OPERATOR_NS}                                              ${OPERATOR_NAMESPACE}
${APPLICATIONS_NS}                                          ${APPLICATIONS_NAMESPACE}
${KNATIVE_SERVING_NS}                                       knative-serving
${DSC_NAME}                                                 default-dsc
${KUEUE_LABEL_SELECTOR}                                     app.kubernetes.io/name=kueue
${KUEUE_DEPLOYMENT_NAME}                                    kueue-controller-manager
${RAY_LABEL_SELECTOR}                                       app.kubernetes.io/name=kuberay
${RAY_DEPLOYMENT_NAME}                                      kuberay-operator
${TRAINING_LABEL_SELECTOR}                                  app.kubernetes.io/name=training-operator
${TRAINING_DEPLOYMENT_NAME}                                 kubeflow-training-operator
${TRAINER_LABEL_SELECTOR}                                   app.kubernetes.io/name=trainer
${TRAINER_DEPLOYMENT_NAME}                                  kubeflow-trainer-controller-manager
${AIPIPELINES_LABEL_SELECTOR}                               app.kubernetes.io/name=data-science-pipelines-operator
${AIPIPELINES_DEPLOYMENT_NAME}                              data-science-pipelines-operator-controller-manager
${ODH_MODEL_CONTROLLER_LABEL_SELECTOR}                      app=odh-model-controller
${ODH_MODEL_CONTROLLER_DEPLOYMENT_NAME}                     odh-model-controller
${MODELREGISTRY_CONTROLLER_LABEL_SELECTOR}                  control-plane=model-registry-operator
${MODELREGISTRY_CONTROLLER_DEPLOYMENT_NAME}                 model-registry-operator-controller-manager
${KSERVE_CONTROLLER_MANAGER_LABEL_SELECTOR}                 control-plane=kserve-controller-manager
${KSERVE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}                kserve-controller-manager
${TRUSTYAI_CONTROLLER_MANAGER_LABEL_SELECTOR}               app.kubernetes.io/part-of=trustyai
${TRUSTYAI_CONTROLLER_MANAGER_DEPLOYMENT_NAME}              trustyai-service-operator-controller-manager
${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}          app.kubernetes.io/part-of=feastoperator
${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}         feast-operator-controller-manager
${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}          app.kubernetes.io/name=dc-controller
${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}         dc-controller-manager
${OGX_CONTROLLER_MANAGER_LABEL_SELECTOR}                    app.kubernetes.io/name=ogx-k8s-operator
${OGX_CONTROLLER_MANAGER_DEPLOYMENT_NAME}                   ogx-k8s-operator-controller-manager
${MLFLOWOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}         app.kubernetes.io/name=mlflow-operator
${MLFLOWOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}        mlflow-operator-controller-manager
# maas-controller pod/deployment labels from AGO manager.yaml (stable across ODH/RHOAI;
# part-of may be models-as-a-service or aigateway depending on platform overlay)
${MODELSASSERVICE_CONTROLLER_MANAGER_LABEL_SELECTOR}        control-plane=maas-controller
${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}       maas-controller
${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}              app.kubernetes.io/name=ai-gateway-operator
${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}             ai-gateway-operator
${BATCHGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}           app.kubernetes.io/name=llm-d-batch-gateway-operator
${BATCHGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}          llm-d-batch-gateway-operator
${SPARKOPERATOR_LABEL_SELECTOR}                             app.kubernetes.io/name=spark-operator
${SPARKOPERATOR_DEPLOYMENT_NAME}                            spark-operator-controller
${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}   app.kubernetes.io/name=mcp-lifecycle-module-operator
${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}  mcp-lifecycle-module-operator-controller-manager
${NOTEBOOK_CONTROLLER_DEPLOYMENT_LABEL_SELECTOR}            component.opendatahub.io/name=kf-notebook-controller
${NOTEBOOK_CONTROLLER_MANAGER_LABEL_SELECTOR}               component.opendatahub.io/name=odh-notebook-controller
${NOTEBOOK_DEPLOYMENT_NAME}                                 notebook-controller-deployment
${IS_NOT_PRESENT}                                           1
&{SAVED_MANAGEMENT_STATES}
...                                                         RAY=${EMPTY}
...                                                         KUEUE=${EMPTY}
...                                                         TRAINING=${EMPTY}
...                                                         TRAINER=${EMPTY}
...                                                         DASHBOARD=${EMPTY}
...                                                         AIPIPELINES=${EMPTY}
...                                                         MODELREGISTRY=${EMPTY}
...                                                         KSERVE=${EMPTY}
...                                                         AIGATEWAY=${EMPTY}
...                                                         TRUSTYAI=${EMPTY}
...                                                         WORKBENCHES=${EMPTY}
...                                                         FEASTOPERATOR=${EMPTY}
...                                                         DATAREGISTRY=${EMPTY}
...                                                         DATACONNECTHUB=${EMPTY}
...                                                         OGX=${EMPTY}
...                                                         MLFLOWOPERATOR=${EMPTY}
...                                                         MODELSASSERVICE=${EMPTY}
...                                                         SPARKOPERATOR=${EMPTY}
...                                                         BATCHGATEWAY=${EMPTY}
...                                                         MCPLIFECYCLEOPERATOR=${EMPTY}

@{CONTROLLERS_LIST}                                     # dashboard added in Suite Setup, since it's different in RHOAI vs ODH
...                                                     data-science-pipelines-operator-controller-manager
...                                                     kuberay-operator
#...                                                     kueue-controller-manager   # RHOAIENG-34529
...                                                     notebook-controller-deployment
...                                                     odh-model-controller
...                                                     odh-notebook-controller-manager
...                                                     trustyai-service-operator-controller-manager
#...                                                     kserve-controller-manager  # RHOAIENG-27943
#...                                                     kubeflow-training-operator # RHOAIENG-27944


*** Test Cases ***
Validate Kueue Removed To Unmanaged State Transition
    [Documentation]    Validate that the DSC Kueue component Unmanaged state creates the expected resources,
    ...    check that kueue deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    kueue-unmanaged-from-removed
    ...    Integration
    ...    Smoke
    Set DSC Component Removed State And Wait For Completion
    ...    kueue
    ...    ${KUEUE_DEPLOYMENT_NAME}
    ...    ${KUEUE_LABEL_SELECTOR}
    ...    namespace=${KUEUE_NS}
    ...    wait_for_completion=False
    Set DSC Component Unmanaged State And Wait For Completion
    ...    kueue
    ...    ${KUEUE_DEPLOYMENT_NAME}
    ...    ${KUEUE_LABEL_SELECTOR}
    ...    namespace=${KUEUE_NS}

    [Teardown]      Restore Kueue Initial State

Validate Kueue Unmanaged To Removed State Transition
    [Documentation]    Validate that Kueue management state Removed does remove relevant resources when coming from
    ...                Unmanaged state.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    kueue-removed-from-unmanaged
    ...    Integration

    Set DSC Component Unmanaged State And Wait For Completion
    ...    kueue
    ...    ${KUEUE_DEPLOYMENT_NAME}
    ...    ${KUEUE_LABEL_SELECTOR}
    ...    namespace=${KUEUE_NS}
    Set DSC Component Removed State And Wait For Completion
    ...    kueue
    ...    ${KUEUE_DEPLOYMENT_NAME}
    ...    ${KUEUE_LABEL_SELECTOR}
    ...    namespace=${KUEUE_NS}
    ...    wait_for_completion=False

    [Teardown]      Restore Kueue Initial State

Validate Ray Managed State
    [Documentation]    Validate that the DSC Ray component Managed state creates the expected resources,
    ...    check that Ray deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    RHOAIENG-5435
    ...    ray-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    ray
    ...    ${RAY_DEPLOYMENT_NAME}
    ...    ${RAY_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct       ${RAY_DEPLOYMENT_NAME}      ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     ray     ${RAY_DEPLOYMENT_NAME}      ${RAY_LABEL_SELECTOR}       ${SAVED_MANAGEMENT_STATES.RAY}

Validate Ray Removed State
    [Documentation]    Validate that Ray management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-5435
    ...    ray-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    ray
    ...    ${RAY_DEPLOYMENT_NAME}
    ...    ${RAY_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     ray     ${RAY_DEPLOYMENT_NAME}      ${RAY_LABEL_SELECTOR}       ${SAVED_MANAGEMENT_STATES.RAY}

Validate Training Operator Managed State
    [Documentation]    Validate that setting TrainingOperator to Managed is correctly rejected in 3.6+.
    ...    TrainingOperator v1 is obsolete; the DSC v2 validating webhook must block enabling it.
    ...    On v3 storage, patch the v2 API (v3 schema has no trainingoperator field).
    [Tags]
    ...    Operator
    ...    RHOAIENG-6627
    ...    RHOAIENG-84752
    ...    training-managed
    ...    Integration
    ...    Smoke

    Assert Training Operator Managed State Rejected

    [Teardown]      Restore DSC Component State     trainingoperator        ${TRAINING_DEPLOYMENT_NAME}     ${TRAINING_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.TRAINING}

Validate Training Operator Removed State
    [Documentation]    Validate that Training Operator management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-6627
    ...    training-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    trainingoperator
    ...    ${TRAINING_DEPLOYMENT_NAME}
    ...    ${TRAINING_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     trainingoperator        ${TRAINING_DEPLOYMENT_NAME}     ${TRAINING_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.TRAINING}

Validate Trainer Managed State
    [Documentation]    Validate that the DSC Trainer component Managed state creates the expected resources,
    ...    check that Training deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    trainer-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    trainer
    ...    ${TRAINER_DEPLOYMENT_NAME}
    ...    ${TRAINER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct       ${TRAINER_DEPLOYMENT_NAME}     ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     trainer        ${TRAINER_DEPLOYMENT_NAME}     ${TRAINER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.TRAINER}

Validate Trainer Removed State
    [Documentation]    Validate that Trainer management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    trainer-removed
    ...    Integration
    ...    ExcludeOnODH

    Set DSC Component Removed State And Wait For Completion
    ...    trainer
    ...    ${TRAINER_DEPLOYMENT_NAME}
    ...    ${TRAINER_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     trainer      ${TRAINER_DEPLOYMENT_NAME}     ${TRAINER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.TRAINER}

Validate Dashboard Managed State
    [Documentation]    Validate that the DSC Dashboard component Managed state creates the expected resources,
    ...    check that Dashboard deployment is created and all pods are in Ready state
    [Tags]
    ...    Operator
    ...    RHOAIENG-7298
    ...    dashboard-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    dashboard
    ...    ${DASHBOARD_DEPLOYMENT_NAME}
    ...    ${DASHBOARD_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct       ${DASHBOARD_DEPLOYMENT_NAME}        ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     dashboard       ${DASHBOARD_DEPLOYMENT_NAME}        ${DASHBOARD_LABEL_SELECTOR}     ${SAVED_MANAGEMENT_STATES.DASHBOARD}

Validate Dashboard Removed State
    [Documentation]    Validate that Dashboard management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-7298
    ...    dashboard-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    dashboard
    ...    ${DASHBOARD_DEPLOYMENT_NAME}
    ...    ${DASHBOARD_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     dashboard       ${DASHBOARD_DEPLOYMENT_NAME}        ${DASHBOARD_LABEL_SELECTOR}     ${SAVED_MANAGEMENT_STATES.DASHBOARD}

Validate Aipipelines Managed State
    [Documentation]    Validate that the DSC Aipipelines component Managed state creates the expected resources,
    ...    check that Datasciencepipelines deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    RHOAIENG-7298
    ...    operator-aipipelines-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    aipipelines
    ...    ${AIPIPELINES_DEPLOYMENT_NAME}
    ...    ${AIPIPELINES_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct       ${AIPIPELINES_DEPLOYMENT_NAME}     ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     aipipelines        ${AIPIPELINES_DEPLOYMENT_NAME}     ${AIPIPELINES_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.AIPIPELINES}

Validate Aipipelines Removed State
    [Documentation]    Validate that Aipipelines management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-7298
    ...    operator-aipipelines-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    aipipelines
    ...    ${AIPIPELINES_DEPLOYMENT_NAME}
    ...    ${AIPIPELINES_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     aipipelines        ${AIPIPELINES_DEPLOYMENT_NAME}     ${AIPIPELINES_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.AIPIPELINES}

Validate TrustyAi Managed State
    [Documentation]    Validate that the DSC TrustyAi component Managed state creates the expected resources,
    ...    check that TrustyAi deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    RHOAIENG-14018
    ...    trustyai-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    trustyai
    ...    ${TRUSTYAI_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${TRUSTYAI_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${TRUSTYAI_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     trustyai        ${TRUSTYAI_CONTROLLER_MANAGER_DEPLOYMENT_NAME}      ${TRUSTYAI_CONTROLLER_MANAGER_LABEL_SELECTOR}       ${SAVED_MANAGEMENT_STATES.TRUSTYAI}

Validate TrustyAi Removed State
    [Documentation]    Validate that TrustyAi management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-14018
    ...    trustyai-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    trustyai
    ...    ${TRUSTYAI_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${TRUSTYAI_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     trustyai        ${TRUSTYAI_CONTROLLER_MANAGER_DEPLOYMENT_NAME}      ${TRUSTYAI_CONTROLLER_MANAGER_LABEL_SELECTOR}       ${SAVED_MANAGEMENT_STATES.TRUSTYAI}

Validate ModelRegistry Managed State
    [Documentation]    Validate that the DSC ModelRegistry component Managed state creates the expected resources,
    ...    check that ModelRegistry deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    RHOAIENG-10404
    ...    modelregistry-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    modelregistry
    ...    ${MODELREGISTRY_CONTROLLER__DEPLOYMENT_NAME}
    ...    ${MODELREGISTRY_CONTROLLER__LABEL_SELECTOR}
    Check That Image Pull Path Is Correct           ${MODELREGISTRY_CONTROLLER__DEPLOYMENT_NAME}    ${IMAGE_PULL_PATH}

    Check Model Registry Namespace

    [Teardown]      Restore DSC Component State     modelregistry       ${MODELREGISTRY_CONTROLLER__DEPLOYMENT_NAME}        ${MODELREGISTRY_CONTROLLER__LABEL_SELECTOR}     ${SAVED_MANAGEMENT_STATES.MODELREGISTRY}

Validate ModelRegistry Removed State
    [Documentation]    Validate that ModelRegistry management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-10404
    ...    modelregistry-removed
    ...    Integration

    # Properly validate Removed state by first setting to Managed, which will ensure that namspace
    # was created as needed for later validating that namespace persisted when component is Removed
    [Setup]     Set DSC Component Managed State And Wait For Completion     modelregistry       ${MODELREGISTRY_CONTROLLER__DEPLOYMENT_NAME}        ${MODELREGISTRY_CONTROLLER__LABEL_SELECTOR}

    Set DSC Component Removed State And Wait For Completion
    ...    modelregistry
    ...    ${MODELREGISTRY_CONTROLLER__DEPLOYMENT_NAME}
    ...    ${MODELREGISTRY_CONTROLLER__LABEL_SELECTOR}

    # Note: Model Registry namespace will not be deleted when component state changed from Manged to Removed
    Check Model Registry Namespace

    [Teardown]      Restore DSC Component State     modelregistry       ${MODELREGISTRY_CONTROLLER__DEPLOYMENT_NAME}        ${MODELREGISTRY_CONTROLLER__LABEL_SELECTOR}     ${SAVED_MANAGEMENT_STATES.MODELREGISTRY}

Validate KServe Controller Manager Managed State
    [Documentation]    Validate that the DSC KServe Controller Manager component Managed state creates the expected resources,
    ...    check that KServe Controller Manager deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    RHOAIENG-7217
    ...    kserve-controller-manager-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    kserve
    ...    ${KSERVE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${KSERVE_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct           ${KSERVE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     kserve      ${KSERVE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}        ${KSERVE_CONTROLLER_MANAGER_LABEL_SELECTOR}     ${SAVED_MANAGEMENT_STATES.KSERVE}

Validate KServe Controller Manager Removed State
    [Documentation]    Validate that KServe Controller Manager management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-7217
    ...    kserve-controller-manager-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    kserve
    ...    ${KSERVE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${KSERVE_CONTROLLER_MANAGER_LABEL_SELECTOR}

    # With KServe Removed, KNative-Serving CR will not exist regardless of the kserve.serving management state
    Wait Until Keyword Succeeds
    ...    5 min
    ...    0 sec
    ...    Is Resource Present
    ...    KnativeServing
    ...    knative-serving
    ...    ${KNATIVE_SERVING_NS}
    ...    ${IS_NOT_PRESENT}

    [Teardown]      Restore DSC Component State     kserve      ${KSERVE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}        ${KSERVE_CONTROLLER_MANAGER_LABEL_SELECTOR}     ${SAVED_MANAGEMENT_STATES.KSERVE}

Validate Workbenches Managed State
    [Documentation]    Validate that the DSC Workbenches component Managed state creates the expected resources,
    ...    check that Workbenches deployment is created and pods are in Ready state
    [Tags]
    ...    Operator
    ...    workbenches-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    workbenches
    ...    ${NOTEBOOK_DEPLOYMENT_NAME}
    ...    ${NOTEBOOK_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct           ${NOTEBOOK_DEPLOYMENT_NAME}                     ${IMAGE_PULL_PATH}

    Wait For Resources To Be Available
    ...    ${NOTEBOOK_DEPLOYMENT_NAME}
    ...    ${NOTEBOOK_CONTROLLER_DEPLOYMENT_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     workbenches     ${NOTEBOOK_DEPLOYMENT_NAME}     ${NOTEBOOK_CONTROLLER_DEPLOYMENT_LABEL_SELECTOR}        ${SAVED_MANAGEMENT_STATES.WORKBENCHES}

Validate Workbenches Removed State
    [Documentation]    Validate that Workbenches component management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    workbenches-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    workbenches
    ...    ${NOTEBOOK_DEPLOYMENT_NAME}
    ...    ${NOTEBOOK_CONTROLLER_MANAGER_LABEL_SELECTOR}

    Wait For Resources To Be Removed
    ...    ${NOTEBOOK_DEPLOYMENT_NAME}
    ...    ${NOTEBOOK_CONTROLLER_DEPLOYMENT_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     workbenches     ${NOTEBOOK_DEPLOYMENT_NAME}     ${NOTEBOOK_CONTROLLER_MANAGER_LABEL_SELECTOR}       ${SAVED_MANAGEMENT_STATES.WORKBENCHES}

Validate Feastoperator Managed State
    [Documentation]    Validate that the DSC Feastoperator component Managed state creates the expected resources,
    ...    check that FeastOperator deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    feastoperator-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    feastoperator
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     feastoperator       ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}     ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.FEASTOPERATOR}

Validate DataRegistry Managed
    [Documentation]    Validate Data Registry Managed state through the Feast module operator deployment.
    [Tags]    Operator    RHOAIENG-84590    dataregistry-managed    Integration    Smoke

    [Setup]    Prepare Data Component Test

    Set DSC Component Managed State And Wait For Completion
    ...    dataregistry
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    selected_dsc_name=${DSC_NAME}
    Check That Image Pull Path Is Correct
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]    Restore Data Component Test States
    ...    ${SAVED_MANAGEMENT_STATES.DATAREGISTRY}
    ...    ${SAVED_MANAGEMENT_STATES.FEASTOPERATOR}
    ...    ${SAVED_MANAGEMENT_STATES.DATACONNECTHUB}

Validate Data Removed State
    [Documentation]    Validate that data.featureStore and data.dataRegistry share one module operand,
    ...    and that the operand only goes away once the last capability holding it up is Removed.
    ...    Both capabilities are exercised as the one that keeps the module Managed, so a teardown that
    ...    only reacts to one of them is caught.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    RHOAIENG-84590
    ...    RHOAIENG-103219
    ...    RHOAIENG-103220
    ...    data-removed
    ...    dataregistry-removed
    ...    feastoperator-removed
    ...    Integration

    [Setup]    Prepare Data Component Test

    # Data Registry is the last Managed capability: its removal must tear the operand down.
    Set DSC Component Managed State And Wait For Completion
    ...    dataregistry
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    selected_dsc_name=${DSC_NAME}
    Set DSC Component Removed State And Wait For Completion
    ...    dataregistry
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    selected_dsc_name=${DSC_NAME}

    # Feature Store is the last Managed capability: its removal must tear the operand down as well.
    Set DSC Component Managed State And Wait For Completion
    ...    feastoperator
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    selected_dsc_name=${DSC_NAME}
    Set DSC Component Removed State And Wait For Completion
    ...    feastoperator
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    selected_dsc_name=${DSC_NAME}

    [Teardown]    Restore Data Component Test States
    ...    ${SAVED_MANAGEMENT_STATES.DATAREGISTRY}
    ...    ${SAVED_MANAGEMENT_STATES.FEASTOPERATOR}
    ...    ${SAVED_MANAGEMENT_STATES.DATACONNECTHUB}

Validate DataConnectHub Managed State  # robocop: disable:too-long-test-case
    [Documentation]    Validate that the DSC Data Connect Hub component Managed state creates the controller
    ...    deployment and its pod is Ready.
    [Tags]
    ...    Operator
    ...    dataconnecthub-managed
    ...    Integration
    ...    Smoke

    Require Data Connect Hub DSC Component
    Set DSC Component Managed State And Wait For Completion
    ...    dataconnecthub
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]    Restore DSC Component State
    ...    dataconnecthub
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.DATACONNECTHUB}

Validate DataConnectHub Removed State
    [Documentation]    Validate that Data Connect Hub Removed state deletes the controller resources.
    ...    Data Connect Hub defaults to Removed, so first set it to Managed to create the resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    dataconnecthub-removed
    ...    Integration

    [Setup]    Prepare Data Connect Hub Removed State Test

    Set DSC Component Removed State And Wait For Completion
    ...    dataconnecthub
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]    Restore DSC Component State
    ...    dataconnecthub
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.DATACONNECTHUB}

Validate Ogx Managed State
    [Documentation]    Validate that the DSC Ogx component Managed state creates the expected resources,
    ...    check that OGX deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    Ogx-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    ogx
    ...    ${OGX_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${OGX_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${OGX_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     ogx       ${OGX_CONTROLLER_MANAGER_DEPLOYMENT_NAME}     ${OGX_CONTROLLER_MANAGER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.OGX}

Validate Ogx Removed State
    [Documentation]    Validate that Ogx management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    Ogx-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    ogx
    ...    ${OGX_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${OGX_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     ogx       ${OGX_CONTROLLER_MANAGER_DEPLOYMENT_NAME}     ${OGX_CONTROLLER_MANAGER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.OGX}

Validate Mlflowoperator Managed State
    [Documentation]    Validate that the DSC Mlflowoperator component Managed state creates the expected resources,
    ...    check that MlflowOperator deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    mlflowoperator-managed
    ...    Integration
    ...    Smoke

    Set DSC Component Managed State And Wait For Completion
    ...    mlflowoperator
    ...    ${MLFLOWOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MLFLOWOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${MLFLOWOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     mlflowoperator       ${MLFLOWOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}     ${MLFLOWOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.MLFLOWOPERATOR}

Validate Mlflowoperator Removed State
    [Documentation]    Validate that MlflowOperator management state Removed does remove relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    mlflowoperator-removed
    ...    Integration

    Set DSC Component Removed State And Wait For Completion
    ...    mlflowoperator
    ...    ${MLFLOWOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MLFLOWOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     mlflowoperator       ${MLFLOWOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}     ${MLFLOWOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}      ${SAVED_MANAGEMENT_STATES.MLFLOWOPERATOR}

Validate Spark Managed State
    [Documentation]    Validate that the DSC Sparkoperator component Managed state creates the expected resources,
    ...    check that Sparkoperator deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    Smoke
    ...    sparkoperator-managed
    ...    Integration

    Set DSC Component Managed State And Wait For Completion
    ...    sparkoperator
    ...    ${SPARKOPERATOR_DEPLOYMENT_NAME}
    ...    ${SPARKOPERATOR_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct       ${SPARKOPERATOR_DEPLOYMENT_NAME}      ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     sparkoperator
    ...    ${SPARKOPERATOR_DEPLOYMENT_NAME}      ${SPARKOPERATOR_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.SPARKOPERATOR}

Validate Spark Removed State
    [Documentation]    Validate that Sparkoperator management state Removed does remove relevant resources.
    ...                Since sparkoperator is in dev preview and defaults to Removed state, first set it to Managed
    ...                to ensure resources exist before testing removal.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    sparkoperator-removed
    ...    Integration

    # Properly validate Removed state by first setting to Managed, which will ensure that resources
    # are created as needed for later validating that they are removed when component is set to Removed
    [Setup]     Set DSC Component Managed State And Wait For Completion     sparkoperator
    ...    ${SPARKOPERATOR_DEPLOYMENT_NAME}        ${SPARKOPERATOR_LABEL_SELECTOR}

    Set DSC Component Removed State And Wait For Completion
    ...    sparkoperator
    ...    ${SPARKOPERATOR_DEPLOYMENT_NAME}
    ...    ${SPARKOPERATOR_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     sparkoperator
    ...    ${SPARKOPERATOR_DEPLOYMENT_NAME}      ${SPARKOPERATOR_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.SPARKOPERATOR}

Validate Mcplifecycleoperator Managed State
    [Documentation]    Validate that the DSC Mcplifecycleoperator component Managed state creates the expected resources,
    ...    check that MCP Lifecycle Module Operator deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    Smoke
    ...    mcplifecycleoperator-managed
    ...    Integration

    Set DSC Component Managed State And Wait For Completion
    ...    mcplifecycleoperator
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     mcplifecycleoperator
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.MCPLIFECYCLEOPERATOR}

Validate Mcplifecycleoperator Removed State
    [Documentation]    Validate that Mcplifecycleoperator management state Removed does remove relevant resources.
    ...                Since mcplifecycleoperator is in tech preview and defaults to Removed state, first set it to Managed
    ...                to ensure resources exist before testing removal.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    mcplifecycleoperator-removed
    ...    Integration

    [Setup]     Set DSC Component Managed State And Wait For Completion     mcplifecycleoperator
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}

    Set DSC Component Removed State And Wait For Completion
    ...    mcplifecycleoperator
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     mcplifecycleoperator
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MCPLIFECYCLEOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.MCPLIFECYCLEOPERATOR}

Validate AIGateway Managed State
    [Documentation]    Validate that the DSC AIGateway component Managed state creates the expected resources,
    ...    check that AIGateway deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    Smoke
    ...    aigateway-managed
    ...    Integration

    Set DSC Component Managed State And Wait For Completion
    ...    aigateway
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct       ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}      ${IMAGE_PULL_PATH}

    [Teardown]      Restore DSC Component State     aigateway
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}      ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}

Validate AIGateway Removed State
    [Documentation]    Validate that AIGateway management state Removed does remove relevant resources.
    ...                Since aigateway defaults to Removed state, first set it to Managed
    ...                to ensure resources exist before testing removal.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    aigateway-removed
    ...    Integration

    [Setup]     Set DSC Component Managed State And Wait For Completion     aigateway
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}        ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}

    Set DSC Component Removed State And Wait For Completion
    ...    aigateway
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore DSC Component State     aigateway
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}      ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}

Validate BatchGateway Managed State
    [Documentation]    Validate that the DSC BatchGateway nested component Managed state
    ...    creates the expected resources
    [Tags]
    ...    Operator
    ...    batchgateway-managed
    ...    Integration
    ...    Smoke

    Set DSC Nested Component Managed State And Wait For Completion
    ...    aigateway
    ...    batchGateway
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore Nested Component And Parent State
    ...    aigateway    batchGateway
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${BATCHGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.BATCHGATEWAY}    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}

Validate BatchGateway Removed State
    [Documentation]    Validate that BatchGateway management state Removed does remove
    ...    relevant resources.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    batchgateway-removed
    ...    Integration

    [Setup]     Set DSC Nested Component Managed State And Wait For Completion
    ...    aigateway    batchGateway
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}

    Set DSC Nested Component Removed State And Wait For Completion
    ...    aigateway
    ...    batchGateway
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore Nested Component And Parent State
    ...    aigateway    batchGateway
    ...    ${BATCHGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${BATCHGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.BATCHGATEWAY}    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}

Validate Modelsasservice Managed State
    [Documentation]    Validate that the DSC Modelsasservice component Managed state creates the expected resources,
    ...    check that ModelsAsAService deployment is created and pod is in Ready state
    [Tags]
    ...    Operator
    ...    modelsasservice-managed
    ...    Integration
    ...    Smoke

    Set DSC Nested Component Managed State And Wait For Completion
    ...    aigateway
    ...    modelsAsAService
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_LABEL_SELECTOR}
    Check That Image Pull Path Is Correct
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${IMAGE_PULL_PATH}

    [Teardown]      Restore Nested Component And Parent State
    ...    aigateway    modelsAsAService
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${MODELSASSERVICE_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.MODELSASSERVICE}    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}

Validate Modelsasservice Removed State
    [Documentation]    Validate that disabling MaaS removes the maas-controller deployment.
    ...    Nested modelsAsAService=Removed alone does not reliably tear down maas-controller
    ...    while aigateway stays Managed on current RHOAI builds (AGO/maas self-teardown gap).
    ...    Disable the AIGateway parent as well so the module (and MaaS) are fully removed.
    [Tags]
    ...    Operator
    ...    Tier1
    ...    modelsasservice-removed
    ...    Integration

    # Ensure MaaS is present so removal is meaningful
    Set DSC Nested Component Managed State And Wait For Completion
    ...    aigateway
    ...    modelsAsAService
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_LABEL_SELECTOR}

    Set Nested Component State    aigateway    modelsAsAService    Removed
    Set Component State    aigateway    Removed
    Wait For Resources To Be Removed
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_LABEL_SELECTOR}

    [Teardown]      Restore Nested Component And Parent State
    ...    aigateway    modelsAsAService
    ...    ${MODELSASSERVICE_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${MODELSASSERVICE_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${AIGATEWAY_CONTROLLER_MANAGER_DEPLOYMENT_NAME}    ${AIGATEWAY_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ...    ${SAVED_MANAGEMENT_STATES.MODELSASSERVICE}    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}

Validate Support For Configuration Of Controller Resources
    [Documentation]    Validate support for configuration of controller resources in component deployments
    [Tags]    Operator    Tier1    ODS-2664      Integration     RHOAIENG-12811
    FOR   ${controller}    IN    @{CONTROLLERS_LIST}
        ${new_cpu_limit}=  Set Variable  1001m
        ${new_memory_limit}=  Set Variable  4001Mi
        ${new_image}=  Set Variable  registry.invalid/test:latest
        ${new_replicas}  Set Variable  0

        # overwrite some fields
        Patch Controller Deployment  ${controller}  /spec/template/spec/containers/0/resources/limits/cpu  '${new_cpu_limit}'
        Patch Controller Deployment  ${controller}  /spec/template/spec/containers/0/resources/limits/memory  '${new_memory_limit}'
        Patch Controller Deployment  ${controller}  /spec/template/spec/containers/0/image  '${new_image}'
        Patch Controller Deployment  ${controller}  /spec/replicas  ${new_replicas}

        Sleep    45s  Give time for operator to potentially reconcile our changes

        # verify the allowlisted values are kept, non-allowlisted are reverted
        Verify Deployment Patch Was Not Reverted  ${controller}  .spec.template.spec.containers[0].resources.limits.cpu  ${new_cpu_limit}
        Verify Deployment Patch Was Not Reverted  ${controller}  .spec.template.spec.containers[0].resources.limits.memory  ${new_memory_limit}
        Verify Deployment Patch Was Not Reverted      ${controller}  .spec.replicas  ${new_replicas}
        Verify Deployment Patch Was Reverted  ${controller}  .spec.template.spec.containers[0].image  ${new_image}

        # annotate the deployment so that the operator ignores the allowlist
        Run  oc annotate deployment -n ${APPLICATIONS_NAMESPACE} ${controller} opendatahub.io/managed=true

        # verify that all values get reverted
        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.template.spec.containers[0].resources.limits.cpu  ${new_cpu_limit}
        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.template.spec.containers[0].resources.limits.memory  ${new_memory_limit}
        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.replicas  ${new_replicas}

        # patch again and verify that values get reverted immediately when the annotation is already in place
        Patch Controller Deployment  ${controller}  /spec/template/spec/containers/0/resources/limits/cpu  '${new_cpu_limit}'
        Patch Controller Deployment  ${controller}  /spec/template/spec/containers/0/resources/limits/memory  '${new_memory_limit}'
        Patch Controller Deployment  ${controller}  /spec/template/spec/containers/0/image  '${new_image}'
        Patch Controller Deployment  ${controller}  /spec/replicas  ${new_replicas}

        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.template.spec.containers[0].resources.limits.cpu  ${new_cpu_limit}
        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.template.spec.containers[0].resources.limits.memory  ${new_memory_limit}
        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.template.spec.containers[0].image  ${new_image}
        Wait Until Keyword Succeeds    3 min  10 s
        ...     Verify Deployment Patch Was Reverted  ${controller}  .spec.replicas  ${new_replicas}
    END

    [Teardown]   Restore Component Deployments


*** Keywords ***
Suite Setup
    [Documentation]    Suite Setup
    RHOSi Setup
    ${DSC_SPEC}=    Get DataScienceCluster Spec    ${DSC_NAME}
    Log To Console    DSC Spec: ${DSC_SPEC}
    Wait For DSC Ready State    ${OPERATOR_NS}     ${DSC_NAME}
    ${SAVED_MANAGEMENT_STATES.RAY}=     Get DSC Component State    ${DSC_NAME}    ray    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.KUEUE}=     Get DSC Component State    ${DSC_NAME}    kueue    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.TRAINING}=     Get DSC Component State    ${DSC_NAME}    trainingoperator    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.TRAINER}=     Get DSC Component State     ${DSC_NAME}     trainer    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.DASHBOARD}=     Get DSC Component State    ${DSC_NAME}    dashboard    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.AIPIPELINES}=     Get DSC Component State    ${DSC_NAME}    aipipelines    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.MODELREGISTRY}=     Get DSC Component State    ${DSC_NAME}    modelregistry    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.KSERVE}=     Get DSC Component State    ${DSC_NAME}    kserve    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.AIGATEWAY}=    Get DSC Component State    ${DSC_NAME}    aigateway    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.TRUSTYAI}=     Get DSC Component State    ${DSC_NAME}    trustyai    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.WORKBENCHES}=    Get DSC Component State    ${DSC_NAME}    workbenches    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.FEASTOPERATOR}=    Get DSC Component State    ${DSC_NAME}    feastoperator    ${OPERATOR_NS}
    ${dataregistry_state}=    Get DSC Component State    ${DSC_NAME}    dataregistry    ${OPERATOR_NS}
    Set To Dictionary    ${SAVED_MANAGEMENT_STATES}    DATAREGISTRY    ${dataregistry_state}
    ${dataconnecthub_state}=    Get DSC Component State    ${DSC_NAME}    dataconnecthub    ${OPERATOR_NS}
    Set To Dictionary    ${SAVED_MANAGEMENT_STATES}    DATACONNECTHUB    ${dataconnecthub_state}
    ${SAVED_MANAGEMENT_STATES.OGX}=    Get DSC Component State    ${DSC_NAME}    ogx    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.MLFLOWOPERATOR}=    Get DSC Component State    ${DSC_NAME}    mlflowoperator    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.SPARKOPERATOR}=    Get DSC Component State    ${DSC_NAME}    sparkoperator
    ...    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.MCPLIFECYCLEOPERATOR}=    Get DSC Component State    ${DSC_NAME}    mcplifecycleoperator
    ...    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.BATCHGATEWAY}=    Get DSC Nested Component State    ${DSC_NAME}
    ...    aigateway    batchGateway    ${OPERATOR_NS}
    ${SAVED_MANAGEMENT_STATES.MODELSASSERVICE}=    Get DSC Nested Component State
    ...    ${DSC_NAME}    aigateway    modelsAsAService    ${OPERATOR_NS}
    Set Suite Variable    ${SAVED_MANAGEMENT_STATES}
    Append To List  ${CONTROLLERS_LIST}    ${DASHBOARD_DEPLOYMENT_NAME}

Data Registry DSC Component Is Supported
    [Documentation]    Check whether the served v3 DSC schema has the Data Registry component field.
    ${schema_path}=    Catenate    SEPARATOR=
    ...    {.spec.versions[?(@.name=="v3")].schema.openAPIV3Schema
    ...    .properties.spec.properties.components.properties.data.properties.dataRegistry}
    ${rc}    ${schema}=    Run And Return Rc And Output
    ...    oc get crd datascienceclusters.datasciencecluster.opendatahub.io -o jsonpath='${schema_path}'
    Should Be Equal As Integers    ${rc}    0    msg=Unable to inspect the DataScienceCluster v3 schema
    ${supported}=    Run Keyword And Return Status    Should Not Be Empty    ${schema}
    RETURN    ${supported}

Require Data Registry DSC Component
    [Documentation]    Skip the Data Registry integration test when the served DSC schema lacks its field.
    ${supported}=    Data Registry DSC Component Is Supported
    Skip If    not ${supported}    Data Registry is only available in DSC schemas that expose data.dataRegistry.

Data Connect Hub DSC Component Is Supported
    [Documentation]    Check whether the served v3 DSC schema has the Data Connect Hub component field.
    ${schema_path}=    Catenate    SEPARATOR=
    ...    {.spec.versions[?(@.name=="v3")].schema.openAPIV3Schema
    ...    .properties.spec.properties.components.properties.data.properties.dataConnectHub}
    ${rc}    ${schema}=    Run And Return Rc And Output
    ...    oc get crd datascienceclusters.datasciencecluster.opendatahub.io -o jsonpath='${schema_path}'
    Should Be Equal As Integers    ${rc}    0    msg=Unable to inspect the DataScienceCluster v3 schema
    ${supported}=    Run Keyword And Return Status    Should Not Be Empty    ${schema}
    RETURN    ${supported}

Require Data Connect Hub DSC Component
    [Documentation]    Skip the DCH integration tests when the served DSC schema lacks its field.
    ${supported}=    Data Connect Hub DSC Component Is Supported
    Skip If    not ${supported}    Data Connect Hub is only available in DSC schemas that expose data.dataConnectHub.

Prepare Data Component Test
    [Documentation]    Isolate the data module by removing Feature Store, Data Registry, and DCH,
    ...    so the tests that follow enable exactly one capability at a time.
    Require Data Registry DSC Component
    Set Component State    feastoperator    Removed    ${DSC_NAME}
    Set Component State    dataregistry    Removed    ${DSC_NAME}
    ${dch_supported}=    Data Connect Hub DSC Component Is Supported
    IF    ${dch_supported}
        Set Component State    dataconnecthub    Removed    ${DSC_NAME}
    END
    Wait For Resources To Be Removed
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    IF    ${dch_supported}
        Wait For Resources To Be Removed
        ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
        ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}
    END

Restore Data Component Test States
    [Documentation]    Restore the original Data Registry, Feature Store, and DCH states after the isolated test.
    [Arguments]    ${dataregistry_state}    ${feastoperator_state}    ${dataconnecthub_state}
    ${supported}=    Data Registry DSC Component Is Supported
    IF    not ${supported}    RETURN
    Set Component State    dataregistry    ${dataregistry_state}    ${DSC_NAME}
    Set Component State    feastoperator    ${feastoperator_state}    ${DSC_NAME}
    ${dataregistry_enabled}=    Evaluate    '${dataregistry_state}' in ('Managed', 'Unmanaged')
    ${feastoperator_enabled}=    Evaluate    '${feastoperator_state}' in ('Managed', 'Unmanaged')
    ${data_module_enabled}=    Evaluate    ${dataregistry_enabled} or ${feastoperator_enabled}
    IF    ${data_module_enabled}
        Wait For Resources To Be Available
        ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
        ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    ELSE
        Wait For Resources To Be Removed
        ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
        ...    ${FEASTOPERATOR_CONTROLLER_MANAGER_LABEL_SELECTOR}
    END
    ${dch_supported}=    Data Connect Hub DSC Component Is Supported
    IF    ${dch_supported}
        Set Component State    dataconnecthub    ${dataconnecthub_state}    ${DSC_NAME}
        ${dataconnecthub_enabled}=    Evaluate    '${dataconnecthub_state}' in ('Managed', 'Unmanaged')
        IF    ${dataconnecthub_enabled}
            Wait For Resources To Be Available
            ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
            ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}
        ELSE
            Wait For Resources To Be Removed
            ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
            ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}
        END
    END

Prepare Data Connect Hub Removed State Test
    [Documentation]    Skip unsupported DSCs, then enable DCH before testing its removal.
    Require Data Connect Hub DSC Component
    Set DSC Component Managed State And Wait For Completion
    ...    dataconnecthub
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_DEPLOYMENT_NAME}
    ...    ${DATACONNECTHUB_CONTROLLER_MANAGER_LABEL_SELECTOR}

Restore Kueue Initial State
    [Documentation]    Keyword to restore the initial state of the Kueue component. If the restored state is Unmanaged
    ...                we need to ensure the Kueue Operator is installed, if not, we need to make sure is not installed.
    ${kueue_installed} =   Check If Operator Is Installed Via CLI      ${KUEUE_OP_NAME}
    IF    not ${kueue_installed}
          Install Kueue Dependencies
    END
    Set Component State    kueue    ${SAVED_MANAGEMENT_STATES.KUEUE}

Check Controller Conditions Are Accomplished
    [Documentation]    Wait for the conditions related to a specific controller are accomplished
    [Arguments]    ${controller}

    @{d_obj}=    OpenShiftLibrary.Oc Get
    ...    kind=Deployment
    ...    name=${controller}
    ...    namespace=${APPLICATIONS_NAMESPACE}
    &{d_obj_dictionary}=    Set Variable    ${d_obj}[0]
    ${cpu_limit}=    Set Variable    ${d_obj_dictionary.spec.template.spec.containers[0].resources.limits.cpu}
    ${memory_limit}=    Set Variable    ${d_obj_dictionary.spec.template.spec.containers[0].resources.limits.memory}
    Should Match    ${d_obj_dictionary.spec.template.spec.containers[0].resources.limits.cpu}    ${cpu_limit}
    Should Match    ${d_obj_dictionary.spec.template.spec.containers[0].resources.limits.memory}    ${memory_limit}
    Should Not Match    ${d_obj_dictionary.spec.template.spec.serviceAccountName}    random-sa-name

Patch Controller Deployment
    [Arguments]    ${controller}  ${patch_path}  ${patch_value}
    ${rc}   ${out}=    Run And Return Rc And Output
    ...    oc patch Deployment ${controller} -n ${APPLICATIONS_NAMESPACE} --type=json -p="[{'op': 'replace', 'path': '${patch_path}', 'value': ${patch_value}}]"    # robocop: disable
    Log To Console    ${out}
    Should Be Equal As Integers    ${rc}    ${0}

Verify Deployment Patch Was Not Reverted
    [Arguments]    ${controller}  ${json_path}  ${expected}
    ${rc}  ${actual}=  Run And Return Rc And Output    oc get deployment -n ${APPLICATIONS_NAMESPACE} ${controller} -o jsonpath='{${json_path}}'
    Should Be Equal    ${actual}  ${expected}

Verify Deployment Patch Was Reverted
    [Arguments]    ${controller}  ${json_path}  ${expected}
    ${rc}  ${actual}=  Run And Return Rc And Output    oc get deployment -n ${APPLICATIONS_NAMESPACE} ${controller} -o jsonpath='{${json_path}}'
    Should Not Be Equal    ${actual}  ${expected}

Restore Component Deployments
    FOR   ${controller}    IN    @{CONTROLLERS_LIST}
        # delete the Deployment resource for operator to recreate
        Run  oc delete Deployment ${controller} -n ${APPLICATIONS_NAMESPACE}
    END

Restore Nested Component And Parent State
    [Documentation]    Restore both a nested component and its parent component to their original states.
    ...                Restores nested component first, then parent component to handle dependencies correctly.
    [Arguments]    ${parent_component}    ${nested_component}    ${nested_deployment_name}    ${nested_label_selector}
    ...            ${parent_deployment_name}    ${parent_label_selector}    ${nested_saved_state}    ${parent_saved_state}

    # First restore the nested component
    Restore DSC Nested Component State
    ...    ${parent_component}
    ...    ${nested_component}
    ...    ${nested_deployment_name}
    ...    ${nested_label_selector}
    ...    ${nested_saved_state}

    # Then restore the parent component to its original state
    # This ensures parent is in the correct state after the test
    Restore DSC Component State
    ...    ${parent_component}
    ...    ${parent_deployment_name}
    ...    ${parent_label_selector}
    ...    ${parent_saved_state}
