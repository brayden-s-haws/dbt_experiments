{% docs customer %}
A person that buys from the store. Each customer is billed on invoices and is assigned one employee as their support representative.
{% enddocs %}

{% docs customer_id %}
The natural business key for a customer.
{% enddocs %}

{% docs employee %}
A staff member of the store. Every employee reports to a manager except the one at the top of the org chart, and some act as support representatives for customers.
{% enddocs %}

{% docs employee_id %}
The natural business key for an employee.
{% enddocs %}

{% docs invoice %}
A record of a sale made by the store. Each invoice bills one customer, and its line detail lives in invoice_lines.
{% enddocs %}

{% docs invoice_id %}
The natural business key for an invoice.
{% enddocs %}

{% docs invoice_line %}
One track sold on one invoice. The lowest grain in the sales data. Each line belongs to one invoice and sells one track.
{% enddocs %}

{% docs invoice_line_id %}
The natural business key for an invoice line.
{% enddocs %}

{% docs track %}
A single song or video in the store's catalog, and the product that invoice lines sell. Each track belongs to one album, genre and media type. A track can exist without ever being sold, so anything built to describe the catalog must start from tracks rather than from sales.
{% enddocs %}

{% docs track_id %}
The natural business key for a track.
{% enddocs %}

{% docs album %}
A collection of tracks released under one title. Each album is credited to exactly one artist.
{% enddocs %}

{% docs album_id %}
The natural business key for an album.
{% enddocs %}

{% docs artist %}
A performer or group credited on albums. An artist can exist without any albums.
{% enddocs %}

{% docs artist_id %}
The natural business key for an artist.
{% enddocs %}

{% docs genre %}
A musical or content genre used to classify tracks.
{% enddocs %}

{% docs genre_id %}
The natural business key for a genre.
{% enddocs %}

{% docs media_type %}
The file format a track is delivered in, such as an audio or video encoding.
{% enddocs %}

{% docs media_type_id %}
The natural business key for a media type.
{% enddocs %}

{% docs playlist %}
A named collection of tracks. Playlists reach tracks only through playlist tracks and have no path to invoices, so they sit outside the sales data.
{% enddocs %}

{% docs playlist_id %}
The natural business key for a playlist.
{% enddocs %}
