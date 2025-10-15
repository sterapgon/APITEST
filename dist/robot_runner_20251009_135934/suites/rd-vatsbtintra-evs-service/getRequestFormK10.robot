*** Settings ***
Library    RequestsLibrary
Library    OperatingSystem
Library    Collections
Library    BuiltIn
Library    String
Resource   ../../resources/line_oa.robot
Suite Setup    Select Environment

*** Variables ***
${REQUEST_TIMEOUT}    ${NONE}
${ENV_NAME}           uat
${BASE_URL_UAT}       https://vsintra-uat.rd.go.th
${BASE_URL_PRD}       https://vsintra.rd.go.th
${JSON_FILE_UAT}      data/rd-vatsbtintra-evs-service/getRequestFormK10Vat.json
${JSON_FILE_PRD}      data/rd-vatsbtintra-evs-service/getRequestFormK10Vat.json
# Basic auth for PROD
${BASIC_USER_PRD}     userprd
${BASIC_PASS_PRD}     p@ssw0rd
# Basic auth for UAT
${BASIC_USER_UAT}     usertest
${BASIC_PASS_UAT}     password
# existing effective variables below remain; Select Environment will override as needed.

*** Test Cases ***
getRequestFormK10
    # เน€เธ•เธฃเธตเธขเธก log file เธเนเธญเธเธญเนเธฒเธ JSON เนเธฅเธฐเนเธขเธเนเธเธฅเน€เธ”เธญเธฃเนเน€เธเธเธฒเธฐเธเธญเธเธเธธเธ”เธเธตเน
    ${RUN_TS}=    Get Time
    ${RUN_TS_SAFE}=    Replace String    ${RUN_TS}    :    -
    ${RUN_TS_SAFE}=    Replace String    ${RUN_TS_SAFE}    ${SPACE}    _
    ${RUN_DATE}=    Get Substring    ${RUN_TS}    0    10
    ${RUN_DATE_YYYYMMDD}=    Replace String    ${RUN_DATE}    -    ${EMPTY}
    ${log_parent_dir}=    Set Variable    log_data/all/${RUN_DATE_YYYYMMDD}/getRequestFormK10
    ${log_dir}=    Set Variable    ${log_parent_dir}
    Create Directory    ${log_dir}
    ${suite_safe}=    Replace String    ${SUITE_NAME}    ${SPACE}    _
    ${test_safe}=     Replace String    ${TEST_NAME}     ${SPACE}    _
    ${env_safe}=      Get Variable Value    ${ENV_NAME}    unknown
    ${log_file}=      Set Variable    ${log_dir}/log_${RUN_TS_SAFE}_${suite_safe}__${test_safe}__${env_safe}.txt
    ${ENV_DISPLAY}=    Get Variable Value    ${ENV_NAME}    unknown
    Append To File    ${log_file}    ========================================\n
    Append To File    ${log_file}    Run Timestamp: ${RUN_TS}\n
    Append To File    ${log_file}    Running APIs from: ${JSON_FILE}\n
    Append To File    ${log_file}    Base URL: ${BASE_URL}\n
    Append To File    ${log_file}    Environment: ${ENV_DISPLAY}\n
    ${status}    ${json_text}=    Run Keyword And Ignore Error    Get File    ${JSON_FILE}
    IF    '${status}'!='PASS'
        Append To File    ${log_file}    ERROR: Cannot read JSON file: ${JSON_FILE}\n
        Fail    Cannot read JSON file: ${JSON_FILE}
    END
    ${json_text}=    Evaluate    $json_text.lstrip(u'\ufeff')
    # เธ•เธฃเธงเธเธชเธญเธเนเธฅเธฐเธญเธฑเธเน€เธ”เธ• batchDate เนเธซเนเน€เธเนเธเธงเธฑเธเธ—เธตเนเธเธฑเธเธเธธเธเธฑเธ (เธฃเธนเธเนเธเธ YYYY-MM-DD) เธเนเธญเธเธ”เธณเน€เธเธดเธเธเธฒเธฃเธ•เนเธญ
    ${TODAY_TS}=    Get Time
    ${TODAY_YMD}=   Get Substring    ${TODAY_TS}    0    10
    ${needs_update}=    Evaluate    (lambda d,today: any((((i.get('body') or {}) if isinstance(i,dict) else {}).get('batchDate') != today) for i in (d if isinstance(d,list) else [d]))) (json.loads(r'''${json_text}'''), r'''${TODAY_YMD}''')    json
    IF    ${needs_update}
        ${json_updated}=    Evaluate    (lambda raw,today: (lambda d: [ ([(isinstance(i,dict) and isinstance(i.get('body'),dict) and i['body'].__setitem__('batchDate', today)) for i in (d if isinstance(d,list) else [d])]), json.dumps(d, ensure_ascii=False, indent=4) ][1]) (json.loads(raw))) (r'''${json_text}''', r'''${TODAY_YMD}''')    json
        Append To File    ${log_file}    INFO: Updated batchDate to ${TODAY_YMD} in ${JSON_FILE}\n
        Run Keyword And Ignore Error    Remove File    ${JSON_FILE}
        Create File    ${JSON_FILE}    ${json_updated}
        ${json_text}=    Set Variable    ${json_updated}
    END
    @{api_list}=     Evaluate    (lambda x: x if isinstance(x, list) else [x])(json.loads(r'''${json_text}'''))    json
    @{failures}=     Create List


    FOR    ${api}    IN    @{api_list}
        ${get_url_status}    ${endpoint}=    Run Keyword And Ignore Error    Get From Dictionary    ${api}    url
        IF    '${get_url_status}'!='PASS'
            Append To File    ${log_file}    ========================================\n
            Append To File    ${log_file}    Endpoint: <missing url>\n
            Append To File    ${log_file}    Status: -1\n
            Append To File    ${log_file}    Response:\n
            Append To File    ${log_file}    Missing key 'url' in item\n
            Append To File    ${log_file}    ========================================\n
            Log To Console    ========================================
            Log To Console    Endpoint: <missing url>
            Log To Console    Status: -1
            Log To Console    Response:
            Log To Console    Missing key 'url' in item
            Append To List    ${failures}    <missing url> - -1
            Continue For Loop
        END
        IF    '${ENV_NAME}'=='prod'
            &{headers}=     Create Dictionary
            ...    Content-Type=application/json
            ...    Accept=application/json
            @{basic_auth}=  Create List    ${BASIC_USER_PRD}    ${BASIC_PASS_PRD}
            ${sess_status}    ${sess_msg}=    Run Keyword And Ignore Error    Create Session    api    ${BASE_URL}    headers=${headers}    auth=${basic_auth}    verify=${False}    disable_warnings=${True}
        ELSE
            &{headers}=     Create Dictionary
            ...    Content-Type=application/json
            ...    Accept=application/json
            @{basic_auth}=  Create List    ${BASIC_USER_UAT}    ${BASIC_PASS_UAT}
            ${sess_status}    ${sess_msg}=    Run Keyword And Ignore Error    Create Session    api    ${BASE_URL}    headers=${headers}    auth=${basic_auth}    verify=${False}    disable_warnings=${True}
        END
        IF    '${sess_status}'!='PASS'
            ${status}=    Set Variable    -1
            ${pretty}=    Set Variable    ${sess_msg}
            Append To File    ${log_file}    ========================================\n
            Append To File    ${log_file}    Endpoint: ${endpoint}\n
            Append To File    ${log_file}    Status: ${status}\n
            Append To File    ${log_file}    Response:\n
            Append To File    ${log_file}    ${pretty}\n
            Append To File    ${log_file}    ========================================\n
            Log    ========================================
            Log    Endpoint: ${endpoint}
            Log    Status: ${status}
            Log    <pre>${pretty}</pre>    INFO    html=True
            Log To Console    ========================================
            Log To Console    Endpoint: ${endpoint}
            Log To Console    Status: ${status}
            Log To Console    Response:
            Log To Console    ${pretty}
            Append To List    ${failures}    ${endpoint} - ${status}
            Continue For Loop
        END
        ${has_body}=    Run Keyword And Return Status    Dictionary Should Contain Key    ${api}    body
        IF    ${has_body}
            ${body}=    Set Variable    ${api['body']}
            ${post_status}    ${resp}=    Run Keyword And Ignore Error    POST On Session    api    url=${endpoint}    json=${body}    expected_status=any    timeout=${REQUEST_TIMEOUT}
        ELSE
            ${post_status}    ${resp}=    Run Keyword And Ignore Error    POST On Session    api    url=${endpoint}    expected_status=any    timeout=${REQUEST_TIMEOUT}
        END
        IF    '${post_status}'=='PASS'
            ${status}=    Set Variable    ${resp.status_code}
            ${pretty}=    Evaluate    (json.dumps(json.loads($resp.text), indent=4, ensure_ascii=False) if 'json' in (($resp.headers or {}).get('Content-Type','').lower()) else $resp.text)    json
        ELSE
            ${status}=    Set Variable    -1
            ${pretty}=    Set Variable    ${resp}
        END
        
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

        # เน€เธเธดเนเธกเธเธณเธชเธฑเนเธเธเธตเนเน€เธเธทเนเธญเนเธชเธ”เธเธเธฅเนเธ Console
        Log To Console    ========================================
        Log To Console    Endpoint: ${endpoint}
        Log To Console    Status: ${status}
        Log To Console    Response:
        Log To Console    ${pretty}
        IF    ${status} != 200
            Append To List    ${failures}    ${endpoint} - ${status}
        END
        Notify Line Response    ${endpoint}    ${status}    ${pretty}    ${log_file}
        Log To Console    ========================================
    END

    ${fail_count}=    Get Length    ${failures}
    IF    ${fail_count} > 0
        ${failures_str}=    Catenate    SEPARATOR= |    @{failures}
        Log    Failed endpoints: ${failures_str}
        Fail   ${fail_count} endpoints failed
    END

*** Keywords ***
Select Environment
    IF    '${ENV_NAME}'=='prod'
        Set Suite Variable    ${BASE_URL}    ${BASE_URL_PRD}
        Set Suite Variable    ${JSON_FILE}   ${JSON_FILE_PRD}
    ELSE
        Set Suite Variable    ${BASE_URL}    ${BASE_URL_UAT}
        Set Suite Variable    ${JSON_FILE}   ${JSON_FILE_UAT}
    END
    Load Line OA Settings
