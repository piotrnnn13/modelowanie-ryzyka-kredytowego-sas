libname PROJEKT "/home/u64358886/PROJEKT";

/*zmienna zależna*/
proc sql;
    create table default_client as
    select
        d.client_id,
        case 
            when l.status in ('A','C') then 0
            when l.status in ('B','D') then 1
            else .
        end as default
    from projekt.disp as d
    inner join projekt.loan as l
        on d.account_id = l.account_id;
quit;


/*Charakterystyka klienta */

/*1płeć
określa płeć klienta*/
proc sql;
create table plec as
	select 
	client_id,
	case
		when input(substrn(put(birth_number,6.),3,2),2.) > 50 then "K"
		else "M"
	end as plec
	from projekt.client;	
quit;

/*2staż klienta w banku
okresla roznice dni miedzy data zalozenia konta a data udzielenia kredytu*/
proc sql;
create table staz_klienta as
	select
	c.client_id,
	l.date - a.date as roznica
	from projekt.disp as d
	inner join projekt.account as a
	on d.account_id = a.account_id
	inner join projekt.loan as l
	on a.account_id = l.account_id
	inner join projekt.client as c
	on d.client_id = c.client_id;
quit;

/*data urodzenia klienta*/
proc sql;
create table data_urodzenia_klient as
select
	client_id,	
	mdy(
		case
			when mod(int(birth_number/100),100) > 50
				then mod(int(birth_number/100),100) - 50
			else mod(int(birth_number/100),100)
		end,
		mod(birth_number,100),
		1900+int(birth_number/10000)
	) as data_urodzenia format = date9.
from projekt.client;
quit;

/*3wiek klienta (na dzien przyznania kredytu)*/
proc sql;
create table wiek_klienta as
	select
	d.client_id,
	date,
	data_urodzenia,
	year(date) - year(data_urodzenia) as roznica
	from projekt.disp as d
	inner join projekt.loan as l
	on d.account_id = l.account_id
	inner join work.data_urodzenia_klient as c
	on d.client_id = c.client_id;
quit;

/*4średnie zarobki w regionie*/
proc sql;
	create table srednie_zarobki_w_regionie as
		select client_id, A11 as srednie_zarobki_w_regionie
		from PROJEKT.client
		LEFT JOIN PROJEKT.district
		ON district_id = A1; 
run;

/*5srednia stopa bezrobocia 1995 i 1996 rok*/
proc sql;
	create table stopa_bezrobocia as
		select 
		client_id, 
		mean(A12, A13) as stopa_bezrobocia
		from PROJEKT.client
		LEFT JOIN PROJEKT.district
		ON district_id = A1;
run;

/*6liczba przedsiębiorców na 1000 mieszkańców*/
proc sql;
	create table liczba_przed_na_1000_mieszkancow as
		select client_id, A14 as liczba_przed_na_1000_mieszkancow
		from PROJEKT.client
		LEFT JOIN PROJEKT.district
		ON district_id = A1;
run;

/*7wskaźnik urbanizacji*/
proc sql;
	create table wskaznik_urbanizacji as
	select
		client_id,
		A10 as wskaznik_urbanizacji
	from projekt.client
	left join projekt.district
	on district_id = A1;
quit;

/*8srednia liczba przestepstw*/
proc sql;
	create table liczba_przestepstw as
		select 
		client_id,
		mean(A15,A16) as liczba_przestepstw
		from PROJEKT.client
		LEFT JOIN PROJEKT.district
		ON district_id = A1;
quit;

/*historia relacji z bankiem*/

/* 9częstotliwość wyciągów na poziomie klienta */
proc sql;
    create table czestotliwosc_wyciagow as
    select 
        d.client_id,
        /* wybór pierwszej napotkanej częstotliwości dla właściciela konta */
        case 
            when a.frequency = "POPLATEK MESICNE" then 1
            when a.frequency = "POPLATEK TYDNE" then 2
            when a.frequency = "POPLATEK PO OBRATU" then 3
            else . 
        end as czestotliwosc_wyciagow
    from projekt.disp as d
    inner join projekt.account as a
        on d.account_id = a.account_id
    where d.type = "OWNER";
quit;

/*10 liczba kart kredytowych na klienta*/
proc sql;
    create table liczba_kart as
    select 
        d.client_id,
        count(c.card_id) as liczba_kart
    from projekt.disp as d
    left join projekt.card as c
        on d.disp_id = c.disp_id
    where d.type = "OWNER"
    group by d.client_id;
quit;

/*11typ najwyższej karty dla klienta */
proc sql;
    create table max_card_type as
    select 
        d.client_id,
        max(
            case 
                when c.type = "junior" then 1
                when c.type = "classic" then 2
                when c.type = "gold" then 3
                else 0
            end
        ) as max_card_type
    from projekt.disp as d
    left join projekt.card as c
        on d.disp_id = c.disp_id
    where d.type = "OWNER"
    group by d.client_id;
quit;

/*salda i stabilność finansowa*/

/*12maksymalne saldo klienta*/
proc sql;
    create table maksymalne_saldo as
    select
        c.client_id,
        max(t.balance) as maksymalne_saldo
    from projekt.client as c
    left join projekt.disp as d
    on c.client_id = d.client_id
    left join projekt.trans as t
    on d.account_id = t.account_id
    group by c.client_id;
quit;

/*13minimalne saldo klienta*/
proc sql;
    create table minimalne_saldo as
    select
        c.client_id,
        min(t.balance) as minimalne_saldo
    from projekt.client as c
    left join projekt.disp as d
    on c.client_id = d.client_id
    left join projekt.trans as t
    on d.account_id = t.account_id
    group by c.client_id;
quit;


/*14średnie saldo klienta*/
proc sql;
    create table srednie_saldo as
    select
        c.client_id,
        mean(t.balance) as srednie_saldo
    from projekt.client as c
    left join projekt.disp as d
    on c.client_id = d.client_id
    left join projekt.trans as t
    on d.account_id = t.account_id
    group by c.client_id;
quit;

/*dochody i wydatki*/

/* 15. średnia miesięczna suma wpływów */
proc sql;
    create table wplywy_miesieczne as
    select
        x.client_id,
        mean(x.monthly_income) as avg_monthly_income
    from (
        select
            c.client_id,
            int(t.date/100) as year_month,
            sum(t.amount) as monthly_income
        from projekt.client as c
        inner join projekt.disp as d
            on c.client_id = d.client_id
        inner join projekt.trans as t
            on d.account_id = t.account_id
        where t.type = 'PRIJEM'
        group by c.client_id, calculated year_month
    ) as x
    group by x.client_id;
quit;


/* 16. średnia miesięczna suma wydatków */
proc sql;
    create table wydatki_miesieczne as
    select
        client_id,
        mean(monthly_expense) as avg_monthly_expense
    from (
        select
            c.client_id,
            int(t.date/100) as year_month,
            sum(t.amount) as monthly_expense
        from projekt.client c
        inner join projekt.disp d
            on c.client_id = d.client_id
        inner join projekt.trans t
            on d.account_id = t.account_id
        where t.type = 'VYDAJ'
        group by c.client_id, calculated year_month
    ) x
    group by client_id;
quit;

/* 17. relacja wydatki do dochodów */
proc sql;
    create table relacja_wydatki_dochody as
    select
        coalesce(i.client_id, e.client_id) as client_id,
        e.avg_monthly_expense / i.avg_monthly_income as expense_income_ratio
    from wplywy_miesieczne i
    full join wydatki_miesieczne e
        on i.client_id = e.client_id;
quit;

/* 18. liczba wpływów DUCHOD */
proc sql;
    create table liczba_wplywow_duchod as
    select
        c.client_id,
        count(*) as duchod_income_count
    from projekt.client c
    inner join projekt.disp d
        on c.client_id = d.client_id
    inner join projekt.trans t
        on d.account_id = t.account_id
    where t.k_symbol = 'DUCHOD'
    group by c.client_id;
quit;

/* 19. liczba wypłat gotówki */
proc sql;
    create table liczba_wyplat_gotowka as
    select
        c.client_id,
        count(*) as cash_withdrawal_count
    from projekt.client c
    inner join projekt.disp d
        on c.client_id = d.client_id
    inner join projekt.trans t
        on d.account_id = t.account_id
    where t.operation in ('VYBER', 'VYBER KARTOU')
    group by c.client_id;
quit;

/* 20. udział wypłat kartą w wydatkach */
proc sql;
    create table udzial_wyplat_karta as
    select
        a.client_id,
        card_withdrawals / total_withdrawals as card_withdrawal_share
    from (
        select
            c.client_id,
            sum(case when t.operation = 'VYBER KARTOU' then 1 else 0 end) as card_withdrawals,
            count(*) as total_withdrawals
        from projekt.client c
        inner join projekt.disp d
            on c.client_id = d.client_id
        inner join projekt.trans t
            on d.account_id = t.account_id
        where t.operation in ('VYBER', 'VYBER KARTOU')
        group by c.client_id
    ) a;
quit;

/* 21. liczba stałych zleceń */
proc sql;
    create table liczba_stalych_zlecen as
    select
        c.client_id,
        count(o.order_id) as permanent_order_count
    from projekt.client as c
    inner join projekt.disp as d
        on c.client_id = d.client_id
    inner join projekt.order as o
        on d.account_id = o.account_id
    group by c.client_id;
quit;

/* 22. łączna kwota stałych zleceń */
proc sql;
    create table kwota_stalych_zlecen as
    select
        c.client_id,
        sum(o.amount) as permanent_order_amount
    from projekt.client as c
    inner join projekt.disp as d
        on c.client_id = d.client_id
    inner join projekt.order as o
        on d.account_id = o.account_id
    group by c.client_id;
quit;

/* 23. udział rat kredytowych w stałych zleceniach */
proc sql;
    create table udzial_rat_kredytu as
    select
        a.client_id,
        a.loan_order_amount / a.total_order_amount 
            as loan_payment_share
    from (
        select
            c.client_id,
            sum(o.amount) as total_order_amount,
            sum(case 
                    when o.k_symbol = 'UVER' then o.amount 
                    else 0 
                end) as loan_order_amount
        from projekt.client as c
        inner join projekt.disp as d
            on c.client_id = d.client_id
        inner join projekt.order as o
            on d.account_id = o.account_id
        group by c.client_id
    ) as a;
quit;

/* 24. czy klient miał wcześniej kredyt */
proc sql;
    create table mial_kredyt as
    select
        c.client_id,
        case 
            when count(l.loan_id) > 0 then 1
            else 0
        end as had_loan
    from projekt.client as c
    left join projekt.disp as d
        on c.client_id = d.client_id
    left join projekt.loan as l
        on d.account_id = l.account_id
    group by c.client_id;
quit;

/* 25. kredyt bez problemów */
proc sql;
    create table kredyt_bez_problemow as
    select
        c.client_id,
        case 
            when max(
                case 
                    when l.status in ('B','D') then 1 
                    else 0 
                end
            ) = 0 
            and count(l.loan_id) > 0
            then 1
            else 0
        end as loan_without_problems
    from projekt.client as c
    left join projekt.disp as d
        on c.client_id = d.client_id
    left join projekt.loan as l
        on d.account_id = l.account_id
    group by c.client_id;
quit;

/* 26. liczba transakcji */
proc sql;
    create table liczba_transakcji as
    select
        c.client_id,
        count(t.trans_id) as transaction_count
    from projekt.client c
    left join projekt.disp d
        on c.client_id = d.client_id
    left join projekt.trans t
        on d.account_id = t.account_id
    group by c.client_id;
quit;

/* 27. udział miesięcy z ujemnym saldem */
proc sql;
    create table udzial_miesiecy_ujemne_saldo as
    select
        a.client_id,
        a.months_negative / a.total_months as negative_balance_month_share
    from (
        select
            c.client_id,
            count(distinct int(t.date/100)) as total_months,
            count(distinct case when t.balance < 0 then int(t.date/100) end) 
                as months_negative
        from projekt.client c
        left join projekt.disp d
            on c.client_id = d.client_id
        left join projekt.trans t
            on d.account_id = t.account_id
        group by c.client_id
    ) a;
quit;

/* 28. średnia kwota transakcji */
proc sql;
    create table srednia_kwota_transakcji as
    select
        c.client_id,
        mean(t.amount) as avg_transaction_amount
    from projekt.client c
    left join projekt.disp d
        on c.client_id = d.client_id
    left join projekt.trans t
        on d.account_id = t.account_id
    group by c.client_id;
quit;

/* 29. udział dochodów regularnych */
proc sql;
    create table udzial_dochodu_regularnego as
    select
        a.client_id,
        a.duchod_amount / a.total_income_amount as regular_income_share
    from (
        select
            c.client_id,
            sum(case when t.k_symbol = 'DUCHOD' then t.amount else 0 end) 
                as duchod_amount,
            sum(t.amount) as total_income_amount
        from projekt.client c
        left join projekt.disp d
            on c.client_id = d.client_id
        left join projekt.trans t
            on d.account_id = t.account_id
        where t.type = 'PRIJEM'
        group by c.client_id
    ) a;
quit;

/* 30. liczba miesięcy aktywności */
proc sql;
    create table liczba_miesiecy_aktywnosci as
    select
        c.client_id,
        count(distinct int(t.date/100)) as active_months
    from projekt.client c
    left join projekt.disp d
        on c.client_id = d.client_id
    left join projekt.trans t
        on d.account_id = t.account_id
    group by c.client_id;
quit;

/* odchylenie standardowe salda – stabilność */
proc sql;
    create table odchylenie_salda as
    select
        c.client_id,
        std(t.balance) as std_balance
    from projekt.client as c
    left join projekt.disp as d
        on c.client_id = d.client_id
    left join projekt.trans as t
        on d.account_id = t.account_id
    group by c.client_id;
quit;

/* liczba miesięcy z jakimkolwiek wpływem */
proc sql;
    create table miesiace_z_wplywem as
    select
        c.client_id,
        count(distinct int(t.date/100)) as income_months
    from projekt.client c
    left join projekt.disp d
        on c.client_id = d.client_id
    left join projekt.trans t
        on d.account_id = t.account_id
    where t.type = 'PRIJEM'
    group by c.client_id;
quit;

/* relacja kwoty kredytu do dochodu */
proc sql;
    create table loan_to_income as
    select
        a.client_id,
        a.loan_amount / b.avg_monthly_income as loan_to_income_ratio
    from (
        select
            d.client_id,
            sum(l.amount) as loan_amount
        from projekt.disp d
        inner join projekt.loan l
            on d.account_id = l.account_id
        group by d.client_id
    ) a
    left join wplywy_miesieczne b
        on a.client_id = b.client_id;
quit;

/* zmienność miesięcznych wpływów */
proc sql;
    create table zmiennosc_wplywow as
    select
        x.client_id,
        std(x.monthly_income) / mean(x.monthly_income) 
            as income_variability
    from (
        select
            c.client_id,
            int(t.date/100) as year_month,
            sum(t.amount) as monthly_income
        from projekt.client c
        inner join projekt.disp d
            on c.client_id = d.client_id
        inner join projekt.trans t
            on d.account_id = t.account_id
        where t.type = 'PRIJEM'
        group by c.client_id, calculated year_month
    ) x
    group by x.client_id;
quit;




proc sql;
    create table scoring_final as
    select
        c.client_id,

        /* ===== zmienna zależna ===== */
        def.default,

        /* ===== cechy demograficzne ===== */
        p.plec,
        w.roznica as wiek_klienta,
        s.roznica as staz_klienta,

        sr.srednie_zarobki_w_regionie,
        sb.stopa_bezrobocia,
        lp.liczba_przed_na_1000_mieszkancow,
        wu.wskaznik_urbanizacji,
        lprz.liczba_przestepstw,

        /* ===== relacja z bankiem ===== */
        cw.czestotliwosc_wyciagow,
        coalesce(lk.liczba_kart,0) as liczba_kart,
        coalesce(mct.max_card_type,0) as max_card_type,

        /* ===== salda ===== */
        coalesce(ms.maksymalne_saldo,0) as maksymalne_saldo,
        coalesce(mn.minimalne_saldo,0) as minimalne_saldo,
        coalesce(ss.srednie_saldo,0) as srednie_saldo,

        /* ===== dochody i wydatki ===== */
        coalesce(wm.avg_monthly_income,0) as avg_monthly_income,
        coalesce(wyd.avg_monthly_expense,0) as avg_monthly_expense,
        rwd.expense_income_ratio,

        coalesce(lwg.cash_withdrawal_count,0) as cash_withdrawal_count,
        coalesce(uwk.card_withdrawal_share,0) as card_withdrawal_share,

        /* ===== stałe zobowiązania ===== */
        coalesce(lsz.permanent_order_count,0) as permanent_order_count,
        coalesce(ksz.permanent_order_amount,0) as permanent_order_amount,
        urk.loan_payment_share,

        /* ===== historia kredytowa ===== */
        
		coalesce(lma.active_months,0) as active_months,
		coalesce(os.std_balance, 0) as std_balance,
		coalesce(skt.avg_transaction_amount, 0) as avg_transaction_amount,
		coalesce(lt.transaction_count, 0) as transaction_count,
		coalesce(udr.regular_income_share, 0) as regular_income_share,
		
		im.income_months,
        lti.loan_to_income_ratio,
        iv.income_variability



    from projekt.client as c

    left join default_client def on c.client_id = def.client_id
    left join plec p on c.client_id = p.client_id
    left join wiek_klienta w on c.client_id = w.client_id
    left join staz_klienta s on c.client_id = s.client_id

    left join srednie_zarobki_w_regionie sr on c.client_id = sr.client_id
    left join stopa_bezrobocia sb on c.client_id = sb.client_id
    left join liczba_przed_na_1000_mieszkancow lp on c.client_id = lp.client_id
    left join wskaznik_urbanizacji wu on c.client_id = wu.client_id
    left join liczba_przestepstw lprz on c.client_id = lprz.client_id

    left join czestotliwosc_wyciagow cw on c.client_id = cw.client_id
    left join liczba_kart lk on c.client_id = lk.client_id
    left join max_card_type mct on c.client_id = mct.client_id

    left join maksymalne_saldo ms on c.client_id = ms.client_id
    left join minimalne_saldo mn on c.client_id = mn.client_id
    left join srednie_saldo ss on c.client_id = ss.client_id

    left join wplywy_miesieczne wm on c.client_id = wm.client_id
    left join wydatki_miesieczne wyd on c.client_id = wyd.client_id
    left join relacja_wydatki_dochody rwd on c.client_id = rwd.client_id

    left join liczba_wyplat_gotowka lwg on c.client_id = lwg.client_id
    left join udzial_wyplat_karta uwk on c.client_id = uwk.client_id

    left join liczba_stalych_zlecen lsz on c.client_id = lsz.client_id
    left join kwota_stalych_zlecen ksz on c.client_id = ksz.client_id
    left join udzial_rat_kredytu urk on c.client_id = urk.client_id

	left join liczba_miesiecy_aktywnosci lma 
    on c.client_id = lma.client_id
    left join odchylenie_salda os
    on c.client_id = os.client_id
    
    left join miesiace_z_wplywem im
        on c.client_id = im.client_id

    left join loan_to_income lti
        on c.client_id = lti.client_id

    left join zmiennosc_wplywow iv
        on c.client_id = iv.client_id
       
    left join srednia_kwota_transakcji skt
    on c.client_id = skt.client_id
    
    left join liczba_transakcji lt
    on c.client_id = lt.client_id

	left join udzial_dochodu_regularnego udr
    on c.client_id = udr.client_id;


quit;


proc sql;
    create table projekt.scoring_only_loans as
    select *
    from scoring_final
    where client_id in (
        select distinct d.client_id
        from projekt.disp d
        inner join projekt.loan l
            on d.account_id = l.account_id
        where d.type = "OWNER"
    );
quit;

proc contents data=projekt.scoring_only_loans;
run;

proc means data= projekt.scoring_only_loans nmiss;
run;

proc freq data= projekt.scoring_only_loans;
    tables default;
run;



