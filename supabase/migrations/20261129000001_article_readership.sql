begin;

create schema article_readership;
revoke all on schema article_readership from public, anon, authenticated, service_role;

create table article_readership.daily_views (
    view_date date not null,
    article_id integer not null references public.article(id) on delete cascade,
    view_count bigint not null,
    primary key (view_date, article_id)
);

-- Random per-article receipts make duplicate submissions safe, including retries
-- after an ambiguous network failure. The receipt itself contains no article ID.
create table article_readership.receipts (
    receipt_id uuid primary key,
    view_date date not null
);
create index on article_readership.receipts (view_date);

create table article_readership.daily_request_limits (
    view_date date not null,
    network_key text not null,
    request_count integer not null,
    primary key (view_date, network_key)
);

create function public.record_article_view(p_article_id integer, p_receipt_id uuid, p_network_key text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
    today date := (now() at time zone 'UTC')::date;
begin
    if not exists (select 1 from public.article where id = p_article_id and published) then
        return;
    end if;

    insert into article_readership.receipts (receipt_id, view_date)
    values (p_receipt_id, today)
    on conflict do nothing;
    if not found then
        return;
    end if;

    insert into article_readership.daily_request_limits as limits (view_date, network_key, request_count)
    values (today, p_network_key, 1)
    on conflict (view_date, network_key) do update
    set request_count = limits.request_count + 1
    where limits.request_count < 600;
    if not found then
        delete from article_readership.receipts where receipt_id = p_receipt_id;
        return;
    end if;

    insert into article_readership.daily_views as views (view_date, article_id, view_count)
    values (today, p_article_id, 1)
    on conflict (view_date, article_id) do update
    set view_count = views.view_count + 1;

    delete from article_readership.daily_request_limits where view_date < today;
    delete from article_readership.receipts where view_date < today - 6;
    delete from article_readership.daily_views where view_date < today - 6;
end;
$$;

create function public.get_most_read_articles()
returns table (id integer, title varchar, category varchar, month smallint, year smallint)
language sql
stable
security definer
set search_path = ''
as $$
    select a.id, a.title, a.category, a.month, a.year
    from article_readership.daily_views as views
    join public.article as a on a.id = views.article_id
    where a.published and views.view_date between
        (now() at time zone 'UTC')::date - 6 and (now() at time zone 'UTC')::date
    group by a.id
    order by sum(views.view_count) desc, a.id desc
    limit 5;
$$;

revoke all on function public.record_article_view(integer, uuid, text) from public, anon, authenticated;
revoke all on function public.get_most_read_articles() from public, anon, authenticated;
grant execute on function public.record_article_view(integer, uuid, text) to service_role;
grant execute on function public.get_most_read_articles() to service_role;

commit;
