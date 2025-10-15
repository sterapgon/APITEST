*** Settings ***
Library     BuiltIn
Library     Collections
Library     String

*** Variables ***
${TELEGRAM_BASE_URL}          https://api.telegram.org
${TELEGRAM_CHUNK_SIZE}        3900
${NOTIFICATION_LOG_BASE_URL}  https://drive.google.com/drive/folders/1b5H9rQ9pGMbXYsGHIl1i2nZh0VvLawM6

*** Keywords ***
Load Line OA Settings
    ${bot_token}=    Get Environment Variable    TELEGRAM_BOT_TOKEN    ${EMPTY}
    ${chat_id}=      Get Environment Variable    TELEGRAM_CHAT_ID    ${EMPTY}
    Set Suite Variable    ${TELEGRAM_BOT_TOKEN}    ${bot_token}
    Set Suite Variable    ${TELEGRAM_CHAT_ID}      ${chat_id}
    ${token_status}=    Set Variable If    '${bot_token}'!=''    SET    MISSING
    ${chat_status}=     Set Variable If    '${chat_id}'!=''      SET    MISSING
    Log To Console    สถานะ token ของ Telegram: ${token_status}
    Log To Console    สถานะ chat id ของ Telegram: ${chat_status}


Notify Line Response
    [Arguments]    ${endpoint}    ${http_status}    ${response_text}    ${log_file_path}=${NONE}
    ${token}=    Get Variable Value    ${TELEGRAM_BOT_TOKEN}    ${EMPTY}
    ${chat_id}=  Get Variable Value    ${TELEGRAM_CHAT_ID}      ${EMPTY}
    IF    $token == '' or $chat_id == ''
        Log    ข้ามการแจ้งเตือน Telegram: ไม่มีค่า TELEGRAM_BOT_TOKEN หรือ TELEGRAM_CHAT_ID.    WARN
        Log To Console    ข้ามการแจ้งเตือน Telegram: ไม่มีค่า TELEGRAM_BOT_TOKEN หรือ TELEGRAM_CHAT_ID.
        RETURN
    END
    ${env}=    Get Variable Value    ${ENV_NAME}    unknown
    ${env_display}=    Convert To String    ${env}
    ${env_lower}=    Convert To Lower Case    ${env_display}
    ${allowed_envs}=    Create List    prod    uat
    ${notify_allowed}=    Run Keyword And Return Status    List Should Contain Value    ${allowed_envs}    ${env_lower}
    IF    not ${notify_allowed}
        ${allowed_str}=    Evaluate    ', '.join($allowed_envs)
        Log    ข้ามการแจ้งเตือน Telegram: สภาพแวดล้อม ${env_display} ไม่ได้อยู่ในรายการ [${allowed_str}].    INFO
        Log To Console    ข้ามการแจ้งเตือน Telegram: สภาพแวดล้อม ${env_display} ไม่ได้อยู่ในรายการ [${allowed_str}].
        RETURN
    END
    ${response_type}=    Evaluate    type($response_text).__name__
    IF    '${response_type}'=='str' or '${response_type}'=='unicode'
        ${response_str}=    Set Variable    ${response_text}
    ELSE
        ${response_status}    ${maybe_json}=    Run Keyword And Ignore Error    Evaluate    json.dumps($response_text, ensure_ascii=False, indent=4)    json
        IF    '${response_status}'=='PASS'
            ${response_str}=    Set Variable    ${maybe_json}
        ELSE
            ${response_str}=    Convert To String    ${response_text}
        END
    END
    ${chunk_size}=    Get Variable Value    ${TELEGRAM_CHUNK_SIZE}    3900
    ${chunks}=    Create List
    ${remaining}=    Set Variable    ${response_str}
    ${response_length}=    Get Length    ${remaining}
    IF    ${response_length} == 0
        Append To List    ${chunks}    (ไม่มีข้อมูลตอบกลับ)
    ELSE
        WHILE    ${TRUE}
            ${current_length}=    Get Length    ${remaining}
            IF    ${current_length} <= ${chunk_size}
                Append To List    ${chunks}    ${remaining}
                BREAK
            END
            ${chunk}=    Get Substring    ${remaining}    0    ${chunk_size}
            Append To List    ${chunks}    ${chunk}
            ${remaining}=    Get Substring    ${remaining}    ${chunk_size}
        END
    END
    ${total_parts}=    Get Length    ${chunks}
    ${session_alias}=    Evaluate    f"telegram_{uuid.uuid4().hex}"    uuid
    ${base_url}=    Catenate    SEPARATOR=    ${TELEGRAM_BASE_URL}/bot    ${token}
    ${headers}=    Create Dictionary    Content-Type=application/json
    Create Session    ${session_alias}    ${base_url}    headers=${headers}
    ${log_line}=    Set Variable    โฟลเดอร์บน Drive: ${NOTIFICATION_LOG_BASE_URL}
    IF    '${log_file_path}'!='${NONE}'
        ${log_line}=    Catenate    SEPARATOR=\n    โฟลเดอร์บน Drive: ${NOTIFICATION_LOG_BASE_URL}    ไฟล์ log ในเครื่อง: ${log_file_path}
    END
    ${header_message}=    Catenate    SEPARATOR=\n    [ผลลัพธ์ API]    สภาพแวดล้อม: ${env_display}    จุดเรียกใช้งาน: ${endpoint}    สถานะ HTTP: ${http_status}    จำนวนข้อความ: ${total_parts}    ${log_line}    รายละเอียดคำตอบดูด้านล่าง
    ${header_payload}=    Create Dictionary    chat_id=${chat_id}    text=${header_message}
    ${header_resp}=    Send Telegram Payload With Retry    ${session_alias}    ${header_payload}
    ${header_summary}=    Summarize Telegram Response Body    ${header_resp}
    Log    ส่งข้อความหัวเรื่องไป Telegram ด้วยสถานะ ${header_resp.status_code}: ${header_summary}
    Log To Console    ส่งข้อความหัวเรื่องไป Telegram ด้วยสถานะ ${header_resp.status_code}: ${header_summary}
    FOR    ${idx}    ${chunk}    IN ENUMERATE    ${chunks}
        ${part_number}=    Evaluate    int(${idx}) + 1
        ${part_message}=    Catenate    SEPARATOR=\n    ข้อความที่ ${part_number}/${total_parts}    ${chunk}
        ${part_payload}=    Create Dictionary    chat_id=${chat_id}    text=${part_message}
        ${part_resp}=    Send Telegram Payload With Retry    ${session_alias}    ${part_payload}
        ${part_summary}=    Summarize Telegram Response Body    ${part_resp}
        Log    ส่งข้อความลำดับที่ ${part_number} ไป Telegram ด้วยสถานะ ${part_resp.status_code}: ${part_summary}
        Log To Console    ส่งข้อความลำดับที่ ${part_number} ไป Telegram ด้วยสถานะ ${part_resp.status_code}: ${part_summary}
    END


Send Telegram Payload With Retry
    [Arguments]    ${session_alias}    ${payload}    ${max_attempts}=3    ${initial_delay}=1.0
    ${attempt}=    Set Variable    1
    ${delay}=    Convert To Number    ${initial_delay}
    WHILE    ${attempt} <= ${max_attempts}
        ${response}=    POST On Session    ${session_alias}    url=/sendMessage    json=${payload}    expected_status=any
        ${status}=    Set Variable    ${response.status_code}
        ${json_status}    ${maybe_json}=    Run Keyword And Ignore Error    Evaluate    $response.json()
        ${ok_flag}=    Set Variable    ${False}
        IF    '${json_status}'=='PASS'
            ${ok_status}    ${maybe_ok}=    Run Keyword And Ignore Error    Get From Dictionary    ${maybe_json}    ok
            IF    '${ok_status}'=='PASS'
                ${ok_flag}=    Evaluate    bool(${maybe_ok})
            END
        END
        IF    ${status} >= 200 and ${status} < 300 and ${ok_flag}
            RETURN    ${response}
        END
        IF    ${status} != 429 and ${status} != 500 and ${status} != 502 and ${status} != 503
            RETURN    ${response}
        END
        ${retry_after_raw}=    Evaluate    str(($response.headers or {}).get('Retry-After', '')).strip()
        ${converted_status}    ${maybe_delay}=    Run Keyword And Ignore Error    Evaluate    float(${retry_after_raw})
        IF    '${converted_status}'=='PASS' and ${maybe_delay} > 0
            ${delay}=    Set Variable    ${maybe_delay}
        ELSE IF    ${status} == 429 and '${json_status}'=='PASS'
            ${param_status}    ${parameters}=    Run Keyword And Ignore Error    Get From Dictionary    ${maybe_json}    parameters
            IF    '${param_status}'=='PASS'
                ${retry_status}    ${retry_after}=    Run Keyword And Ignore Error    Get From Dictionary    ${parameters}    retry_after
                IF    '${retry_status}'=='PASS'
                    ${float_status}    ${maybe_retry}=    Run Keyword And Ignore Error    Evaluate    float(${retry_after})
                    IF    '${float_status}'=='PASS' and ${maybe_retry} > 0
                        ${delay}=    Set Variable    ${maybe_retry}
                    END
                END
            END
        END
        Log    จะลองส่งใหม่ใน ${delay} วินาที เนื่องจากสถานะ ${status}.
        Log To Console    จะลองส่งใหม่ใน ${delay} วินาที เนื่องจากสถานะ ${status}.
        Sleep    ${delay}s
        ${attempt}=    Evaluate    ${attempt} + 1
        ${delay}=    Evaluate    min(float(${delay}) * 2, 60)
    END
    RETURN    ${response}


Summarize Telegram Response Body
    [Arguments]    ${response}
    ${json_status}    ${maybe_json}=    Run Keyword And Ignore Error    Evaluate    $response.json()
    IF    '${json_status}'=='PASS'
        ${body_text}=    Evaluate    json.dumps($maybe_json, ensure_ascii=False)    json
    ELSE
        ${body_text}=    Set Variable    ${response.text}
    END
    ${body_text}=    Convert To String    ${body_text}
    ${length}=    Get Length    ${body_text}
    IF    ${length} == 0
        ${body_text}=    Set Variable    (ไม่มีเนื้อหา)
    ELSE IF    ${length} > 200
        ${prefix}=    Get Substring    ${body_text}    0    200
        ${body_text}=    Catenate    ${prefix}...
    END
    RETURN    ${body_text}
