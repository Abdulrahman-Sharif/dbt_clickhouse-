
{{ config(
    materialized='incremental',
    unique_key='user_id',
    incremental_strategy='delete+insert',
    on_schema_change='sync_all_columns'
) }}
with users as (
    select * from {{ source('silver', 'silver_users') }}
),
ads as (
    select * from {{ source('silver', 'silver_users_ads') }}
)
select
    u.user_id,
    u.name,
    count(ads.ad_id) as total_ads,
    sum(ads.clicks) as total_clicks,
    sum(ads.impressions) as total_impressions,
    sum(ads.spend) as total_spend,
    now() as updated_at
from users u
left join ads on u.user_id = ads.user_id
{% if is_incremental() %}
-- Only process users who have new ads since last run
where ads.user_id in (
    select distinct user_id
    from {{ source('silver', 'silver_users_ads') }}
    where created_at > (select max(updated_at) from {{ this }})
)
{% endif %}
group by u.user_id, u.name