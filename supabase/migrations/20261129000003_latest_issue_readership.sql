begin;

drop function public.get_most_read_articles();

create function public.get_latest_issue_most_read(p_featured_id integer)
returns table (id integer, title varchar, category varchar, month smallint, year smallint, img varchar, authors varchar[])
language sql
stable
security definer
set search_path = ''
as $$
    with calendar as (
        select (now() at time zone 'UTC')::date as today
    ), latest_issue as (
        select a.year, a.month
        from public.article as a
        cross join calendar
        where a.published
          and a.month between 1 and 12
          and (a.year, a.month) <= (extract(year from today), extract(month from today))
        order by a.year desc, a.month desc
        limit 1
    )
    select a.id, a.title, a.category, a.month, a.year, a.img, a.authors
    from latest_issue as issue
    join public.article as a on (a.year, a.month) = (issue.year, issue.month)
    cross join calendar
    left join article_readership.daily_views as views
        on views.article_id = a.id and views.view_date between today - 6 and today
    where a.published and a.id is distinct from p_featured_id
    group by a.id
    order by coalesce(sum(views.view_count), 0) desc, a.id asc
    limit 4;
$$;

revoke all on function public.get_latest_issue_most_read(integer) from public, anon, authenticated;
grant execute on function public.get_latest_issue_most_read(integer) to service_role;

commit;
