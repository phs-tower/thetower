begin;

create or replace function public.get_latest_issue_most_read(p_featured_id integer)
returns table (id integer, title varchar, category varchar, month smallint, year smallint, img varchar, authors varchar[])
language sql
stable
security definer
set search_path = ''
as $$
    with calendar as (
        select (now() at time zone 'UTC')::date as today
    ), weekly_views as (
        select views.article_id, sum(views.view_count) as total
        from article_readership.daily_views as views
        cross join calendar
        where views.view_date between today - 6 and today
        group by views.article_id
    )
    select a.id, a.title, a.category, a.month, a.year, a.img, a.authors
    from public.article as a
    cross join calendar
    left join weekly_views as views on views.article_id = a.id
    where a.published
      and a.month between 1 and 12
      and (a.year, a.month) <= (extract(year from today), extract(month from today))
      and a.year * 12 + a.month >= extract(year from today) * 12 + extract(month from today) - 48
      and a.id is distinct from p_featured_id
    order by a.year desc, a.month desc, coalesce(views.total, 0) desc, a.id asc
    limit 4;
$$;

commit;
