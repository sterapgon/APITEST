*** Settings ***
Library     RequestsLibrary
Library     OperatingSystem
Library     Collections
Library     BuiltIn
Library     String
Resource    ../../resources/line_oa.robot
Suite Setup    Select Environment

*** Variables ***
${REQUEST_TIMEOUT}    ${NONE}
#${BASE_URL}     https://vsintra.rd.go.th
#${JSON_FILE_1}  data/transfer/VATTRANFER_PRD.json
#${JSON_FILE_2}  data/transfer/SBTTRANFER_PRD.json

# Environment selection (override via `-v ENV_NAME:prod`)
${ENV_NAME}           uat
${BASE_URL_UAT}       https://vsintra-uat.rd.go.th
${BASE_URL_PRD}       https://vsintra.rd.go.th
${JSON_FILE_1_UAT}    data/transfer/jobTransferDataInternetOn2359_VAT.json
${JSON_FILE_1_PRD}    data/transfer/jobTransferDataInternetOn2359_VAT.json
${JSON_FILE_2_UAT}    data/transfer/jobTransferDataInternetOn2359_SBT.json
${JSON_FILE_2_PRD}    data/transfer/jobTransferDataInternetOn2359_SBT.json
${BASIC_USER_PRD}     userprd
${BASIC_PASS_PRD}     p@ssw0rd
${BASIC_USER_UAT}     usertest
${BASIC_PASS_UAT}     password

*** Test Cases ***
jobTransferDataInternetOn2359_VAT
    Run APIs From JSON File    ${JSON_FILE_1}

jobTransferDataInternetOn2359_SBT
    Run APIs From JSON File    ${JSON_FILE_2}

*** Keywords ***
Select Environment
    IF    '${ENV_NAME}'=='prod'
        Set Suite Variable    ${BASE_URL}       ${BASE_URL_PRD}
        Set Suite Variable    ${JSON_FILE_1}    ${JSON_FILE_1_PRD}
        Set Suite Variable    ${JSON_FILE_2}    ${JSON_FILE_2_PRD}
    ELSE
        Set Suite Variable    ${BASE_URL}       ${BASE_URL_UAT}
        Set Suite Variable    ${JSON_FILE_1}    ${JSON_FILE_1_UAT}
        Set Suite Variable    ${JSON_FILE_2}    ${JSON_FILE_2_UAT}
    END
    Load Line OA Settings


Run APIs From JSON File
    [Arguments]    ${json_file}
    # เน€เธ•เธฃเธตเธขเธก log file เธ•เธฑเนเธเนเธ•เนเธเนเธญเธเธญเนเธฒเธ JSON เน€เธเธทเนเธญเนเธซเนเธกเธต log เนเธกเนเธฅเนเธกเน€เธซเธฅเธงเธ•เธฑเนเธเนเธ•เนเธ•เนเธ
    ${RUN_TS}=    Get Time
    ${RUN_TS_SAFE}=    Replace String    ${RUN_TS}    :    -
    ${RUN_TS_SAFE}=    Replace String    ${RUN_TS_SAFE}    ${SPACE}    _
    ${RUN_DATE}=    Get Substring    ${RUN_TS}    0    10
    ${RUN_DATE_YYYYMMDD}=    Replace String    ${RUN_DATE}    -    ${EMPTY}
    ${log_parent_dir}=    Set Variable    log_data/all/${RUN_DATE_YYYYMMDD}/transfer
    ${log_dir}=    Set Variable    ${log_parent_dir}
    Create Directory    ${log_dir}
    ${suite_safe}=    Replace String    ${SUITE_NAME}    ${SPACE}    _
    ${test_safe}=     Replace String    ${TEST_NAME}     ${SPACE}    _
    ${env_safe}=      Get Variable Value    ${ENV_NAME}    unknown
    ${log_file}=      Set Variable    ${log_dir}/log_${RUN_TS_SAFE}_${suite_safe}__${test_safe}__${env_safe}.txt
    ${ENV_DISPLAY}=   Get Variable Value    ${ENV_NAME}    unknown
    Append To File    ${log_file}    ========================================\n
    Append To File    ${log_file}    Run Timestamp: ${RUN_TS}\n
    Append To File    ${log_file}    Running APIs from: ${json_file}\n
    Append To File    ${log_file}    Base URL: ${BASE_URL}\n
    Append To File    ${log_file}    Environment: ${ENV_DISPLAY}\n
    # เนเธซเธฅเธ”เนเธเธฅเน JSON เธเธฃเนเธญเธกเธ”เธฑเธเธเธฑเธเธเธฃเธ“เธตเธฅเนเธกเน€เธซเธฅเธง
    ${status}    ${json_text}=    Run Keyword And Ignore Error    Get File    ${json_file}
    IF    '${status}'!='PASS'
        Append To File    ${log_file}    ERROR: Cannot read JSON file: ${json_file}\n
        Fail    Cannot read JSON file: ${json_file}
    END
    ${json_text}=    Evaluate    $json_text.lstrip(u'\ufeff')
    @{api_list}=     Evaluate    (lambda x: x if isinstance(x, list) else [x])(json.loads(r'''${json_text}'''))    json
    @{failures}=     Create List


    FOR    ${api}    IN    @{api_list}
        ${endpoint}=    Set Variable    ${api['url']}
        IF    '${ENV_NAME}'=='prod'
            &{headers}=     Create Dictionary
            ...    Content-Type=application/json
            ...    Accept=application/json
            @{basic_auth}=  Create List    ${BASIC_USER_PRD}    ${BASIC_PASS_PRD}
            Create Session    api    ${BASE_URL}    headers=${headers}    auth=${basic_auth}    verify=${False}    disable_warnings=${True}
        ELSE
            &{headers}=     Create Dictionary
            ...    Content-Type=application/json
            ...    Accept=application/json
            @{basic_auth}=  Create List    ${BASIC_USER_UAT}    ${BASIC_PASS_UAT}
            Create Session    api    ${BASE_URL}    headers=${headers}    auth=${basic_auth}    verify=${False}    disable_warnings=${True}
        END
        ${has_body}=    Run Keyword And Return Status    Dictionary Should Contain Key    ${api}    body
        IF    ${has_body}
            ${body}=    Set Variable    ${api['body']}
            ${resp}=    POST On Session    api    url=${endpoint}    json=${body}    expected_status=any    timeout=${REQUEST_TIMEOUT}
        ELSE
            ${resp}=    POST On Session    api    url=${endpoint}    expected_status=any    timeout=${REQUEST_TIMEOUT}
        END
        ${status}=    Set Variable    ${resp.status_code}
        ${pretty}=    Evaluate    (json.dumps(json.loads($resp.text), indent=4, ensure_ascii=False) if 'json' in (($resp.headers or {}).get('Content-Type','').lower()) else $resp.text)    json

        # เน€เธเธตเธขเธ log เธฅเธเนเธเธฅเน
        Append To File    ${log_file}    ========================================\n
        Append To File    ${log_file}    Endpoint: ${endpoint}\n
        Append To File    ${log_file}    Status: ${status}\n
        Append To File    ${log_file}    Response:\n
        Append To File    ${log_file}    ${pretty}\n
        Append To File    ${log_file}    ========================================\n

        # เน€เธเธตเธขเธ log เธฅเธ Robot log เนเธซเนเน€เธซเนเธเน€เธซเธกเธทเธญเธเนเธเนเธเธฅเน (เนเธเน <pre> เน€เธเธทเนเธญเธเธเธฃเธนเธเนเธเธ)
        Log    ========================================
        Log    Endpoint: ${endpoint}
        Log    Status: ${status}
        Log    Response (pretty/Raw):
        Log    <pre>${pretty}</pre>    INFO    html=True

        # เนเธชเธ”เธ log เธเธ Console
        Log To Console    ========================================
        Log To Console    Endpoint: ${endpoint}
        Log To Console    Status: ${status}
        Log To Console    Response:
        Log To Console    ${pretty}
        IF    ${status} != 200
            Append To List    @{failures}    ${endpoint} - ${status}
        END

        Notify Line Response    ${endpoint}    ${status}    ${pretty}    ${log_file}
        Log To Console    ========================================
    END

    # เธชเธฃเธธเธเธเธฅเนเธฅเธฐเธ—เธณเนเธซเนเน€เธ—เธชเธ•เนเธฅเนเธก เธซเธฒเธเธกเธต endpoint เธฅเนเธกเน€เธซเธฅเธง
    ${fail_count}=    Get Length    ${failures}
    IF    ${fail_count} > 0
        ${failures_str}=    Catenate    SEPARATOR= |    @{failures}
        Log    Failed endpoints: ${failures_str}
        Fail   ${fail_count} endpoints failed
    END
