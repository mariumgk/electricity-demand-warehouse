-- Which verified recurring authority-season-hour segments merit review?
SELECT * FROM analytics.vw_review_priorities ORDER BY review_rank,authority_code,season,local_hour;
