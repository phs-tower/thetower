begin;

create or replace function public.get_most_read_articles()
returns table (id integer, title varchar, category varchar, month smallint, year smallint)
language sql
stable
security definer
set search_path = ''
as $$
    with calendar as (
        select (now() at time zone 'UTC')::date as today
    ), current_issue_month as (
        select today, extract(year from today)::integer * 12 + extract(month from today)::integer as month_number
        from calendar
    ), eligible_issues as (
        select a.id, a.title, a.category, a.month, a.year, a.year * 12 + a.month as issue_month
        from public.article as a
        cross join current_issue_month as current_month
        where a.published
          and a.month between 1 and 12
          and a.year * 12 + a.month between current_month.month_number - 48 and current_month.month_number
    ), latest_issue as (
        select max(issue_month) as month_number from eligible_issues
    )
    select a.id, a.title, a.category, a.month, a.year
    from eligible_issues as a
    join article_readership.daily_views as views on views.article_id = a.id
    cross join latest_issue as latest
    cross join current_issue_month as current_month
    where views.view_date between current_month.today - 6 and current_month.today
    group by a.id, a.title, a.category, a.month, a.year, a.issue_month, latest.month_number
    -- Double the newest edition's score and halve the weight for every
    -- three months of distance from that edition.
    order by sum(views.view_count)
        * power(2::numeric, (a.issue_month - latest.month_number) / 3.0)
        * case when a.issue_month = latest.month_number then 2 else 1 end desc,
        a.issue_month desc,
        a.id desc
    limit 5;
$$;

commit;
