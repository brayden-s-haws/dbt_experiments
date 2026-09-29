{% test min_value(model, column_name, min) %}

select {{ column_name }}
from {{ model }}
where {{ column_name }} < {{ min }}

{% endtest %}