-- fields source_id,company,when_text,reason,duplicate_of
SELECT source_id,company,when_text,reason,duplicate_of
FROM excluded JOIN source_events USING(source_id) ORDER BY reason,source_id;
