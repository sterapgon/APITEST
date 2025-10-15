*** Settings ***
Library    RequestsLibrary
Library    OperatingSystem
Library    Collections
Library    BuiltIn

*** Variables ***
#${BASE_URL}    https://vsintra.rd.go.th
${BASE_URL}    https://vsintra-uat.rd.go.th
${JSON_FILE}   VATAFTERPROCESS.json

*** Test Cases ***
VAT AFTERPROCESS SERVICES
    ${json_text}=    Get File    ${JSON_FILE}
    ${api_list}=     Evaluate    json.loads(r'''${json_text}''')    json

    FOR    ${api}    IN    @{api_list}
        ${endpoint}=    Set Variable    ${api['url']}
        ${token}=       Set Variable    ${api['token']}
        &{headers}=     Create Dictionary
        ...    Authorization=${token}
        ...    Content-Type=application/json
        ...    Accept=application/json

        Create Session    api    ${BASE_URL}    headers=${headers}    verify=False    disable_warnings=1
        ${resp}=    POST On Session    api    url=${endpoint}    expected_status=200    timeout=500
        ${json}=    Set Variable    ${resp.json()}
        ${pretty}=    Evaluate    json.dumps(${json}, indent=4, ensure_ascii=False)    json
        
        # เพิ่มคำสั่งนี้เพื่อแสดงผลใน Console
        Log To Console    ========================================
        Log To Console    Endpoint: ${endpoint}
        Log To Console    Response:
        Log To Console    ${pretty}
        Log To Console    ========================================
    END