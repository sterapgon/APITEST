*** Settings ***
Library     RequestsLibrary
Library     OperatingSystem
Library     Collections
Library     BuiltIn

*** Variables ***
#${BASE_URL}     https://vsintra.rd.go.th
${BASE_URL}     https://vsintra-uat.rd.go.th
${JSON_FILE_1}  VATTRANFER.json
${JSON_FILE_2}  SBTTRANFER.json

*** Test Cases ***
VAT TRANSFER SERVICES 1
    Run APIs From JSON File    ${JSON_FILE_1}

SBT TRANSFER SERVICES 2
    Run APIs From JSON File    ${JSON_FILE_2}

*** Keywords ***
Run APIs From JSON File
    [Arguments]    ${json_file}
    ${json_text}=    Get File    ${json_file}
    ${api_list}=     Evaluate    json.loads(r'''${json_text}''')    json

    # สร้างไฟล์ log แยก
    ${log_file}=    Set Variable    log_${json_file}.txt
    Append To File    ${log_file}    ========================================
    Append To File    ${log_file}    Running APIs from: ${json_file}

    FOR    ${api}    IN    @{api_list}
        ${endpoint}=    Set Variable    ${api['url']}
        ${token}=       Set Variable    ${api['token']}
        &{headers}=     Create Dictionary
        ...    Authorization=${token}
        ...    Content-Type=application/json
        ...    Accept=application/json

        Create Session    api    ${BASE_URL}    headers=${headers}    verify=False    disable_warnings=1
        ${resp}=    POST On Session    api    url=${endpoint}    expected_status=200    timeout=500
        ${json}=    Set Variable    ${resp.json()}
        ${pretty}=    Evaluate    json.dumps(${json}, indent=4, ensure_ascii=False)    json

        # เขียน log ลงไฟล์
        Append To File    ${log_file}    ========================================/n
        Append To File    ${log_file}    Endpoint: ${endpoint}
        Append To File    ${log_file}    Response:
        Append To File    ${log_file}    ${pretty}
        Append To File    ${log_file}    ========================================

        # แสดง log บน Console
        Log To Console    ========================================
        Log To Console    Endpoint: ${endpoint}
        Log To Console    Response:
        Log To Console    ${pretty}
        Log To Console    ========================================
    END