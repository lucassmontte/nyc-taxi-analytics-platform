with zones as (

    select * from {{ ref('stg_tlc_taxi__zones') }}

)

select
    zone_id,
    zone_name,
    borough
from zones
