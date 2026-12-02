view: form_single_action {
  derived_table: {
    sql:
      SELECT wp.id AS page_view_id,
        fa.root_id AS form_event_id,
        events.page_urlhost,
        events.page_url,
        domain_sessionid AS session_id,
        mkt_campaign AS campaign,
        action,
        formid,
        formstage,
        CASE WHEN formid = 'FC005E942B274061A110A2CFC42C1EA2' THEN 'Notice'
              WHEN formid = '34F8F542261449CBA35F220B74ADC393' THEN 'Schedule'
              WHEN formid = 'C88D6641F78A4D5FBC383CC50E641CE6' THEN 'Evidence'
              ELSE 'Other' END AS title,
        CASE WHEN message = '' THEN NULL ELSE message END AS message,
        CONVERT_TIMEZONE('UTC', 'America/Vancouver', fa.root_tstamp) AS timestamp,
        CONVERT_TIMEZONE('UTC', 'America/Vancouver', wp.root_tstamp) AS page_view_timestamp,
        DATEDIFF('second', fa.root_tstamp, wp.root_tstamp) AS time_diff,
        CASE WHEN action = 'submit' AND (message = 'success' OR message = 'submit' OR message IS NULL OR message = '') THEN 'submit success'
              WHEN action = 'submit' AND (message = 'emailed') THEN 'submit emailed'
              WHEN action = 'submit' AND message = 'validation-error' THEN 'submit validation error'
              WHEN action = 'submit' AND (message = 'failure' OR message = 'form-error') THEN 'submit form error'
              WHEN action = 'submission-error' OR message = 'submission-error' THEN 'submit form error'
              ELSE NULL
        END AS result
        FROM atomic.ca_bc_gov_form_action_1 AS fa
        JOIN atomic.com_snowplowanalytics_snowplow_web_page_1 AS wp ON fa.root_id = wp.root_id AND fa.root_tstamp = wp.root_tstamp
        JOIN atomic.events ON fa.root_id = events.event_id AND fa.root_tstamp = events.collector_tstamp
                  WHERE {% incrementcondition %} timestamp {% endincrementcondition %} -- this matches the table column used by increment_key
            ;;
    datagroup_trigger:datagroup_15_45
    distribution: "page_view_id"
    sortkeys: ["page_view_id"]
    increment_key: "event_hour" # this, linked with increment_offset, says to consider "timestamp" and
  }

  dimension_group: event {
    type: time
    sql: ${TABLE}.timestamp ;;
  }
  dimension: page_view_id {
    type: string
    label: "Page View ID"
    sql: ${TABLE}.page_view_id ;;
  }
  dimension: page_urlhost {
    type: string
    sql: ${TABLE}.page_urlhost ;;
  }
  dimension: page_url {
    type: string
    sql: ${TABLE}.page_url;;
  }
  dimension: form_event_id {
    label: "Form Event ID"
  }
  dimension: action {}
  dimension: result {}
  dimension: message {}

  dimension: campaign {}

  dimension: formid {
    label: "Form ID"
  }

  dimension: session_id {}

  measure: success_count {
    sql: CASE WHEN (${message} = 'success') THEN 1 ELSE 0 END;;
    type: sum
  }

  measure: success_session_count {
    sql:  CASE WHEN (${message} = 'success') THEN ${session_id} || ${message} ELSE NULL END;;
    type: count_distinct
    sql_distinct_key: ${session_id} || ${message}  ;;
  }

  measure: validation_error_count {
    sql: CASE WHEN (${message} = 'validation-error') THEN 1 ELSE 0 END;;
    type: sum
  }

  measure: validation_error_session_count {
    sql:  CASE WHEN (${message} = 'validation-error') THEN ${session_id} || ${message} ELSE NULL END;;
    type: count_distinct
    sql_distinct_key: ${session_id} || ${message}  ;;
  }

  measure: row_count {
    type: count
  }

  measure: session_count {
    description: "Count of the outcome over distinct Session IDs"
    type: count_distinct
    sql_distinct_key: ${TABLE}.session_id ;;
    sql: ${TABLE}.session_id  ;;
  }


  measure: abandonned_session_count {
    sql:  ${session_count} - ${success_session_count};;
    type: number
  }
}
