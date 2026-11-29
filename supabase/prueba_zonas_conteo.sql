-- SCRUM-80: zonas del conteo en vivo por cámara (12_zonas_conteo.sql).
-- Ejecutar como postgres después de esquema.sql, 06_camaras_zonas.sql y 12_zonas_conteo.sql.
-- Todo se revierte al final. Si algún caso falla, lanza una excepción (el pipeline queda en rojo).
begin;

insert into auth.users(id, email) values
 ('00000000-0000-0000-0000-0000000000c1', 'zonas@example.test'),
 ('00000000-0000-0000-0000-0000000000c2', 'ajeno@example.test');
insert into public.vs_empresas(id, nombre) values
 ('22000000-0000-0000-0000-000000000001', 'Empresa Zonas'),
 ('22000000-0000-0000-0000-000000000002', 'Empresa Ajena');
insert into public.vs_almacenes(id, empresa_id, nombre) values
 ('32000000-0000-0000-0000-000000000001', '22000000-0000-0000-0000-000000000001', 'Central');
insert into public.vs_miembros(user_id, empresa_id, rol) values
 ('00000000-0000-0000-0000-0000000000c1', '22000000-0000-0000-0000-000000000001', 'cliente'),
 ('00000000-0000-0000-0000-0000000000c2', '22000000-0000-0000-0000-000000000002', 'cliente');
insert into public.vs_zonas(id, empresa_id, almacen_id, nombre) values
 ('52000000-0000-0000-0000-000000000001', '22000000-0000-0000-0000-000000000001', '32000000-0000-0000-0000-000000000001', 'Recepción');
insert into public.vs_camaras(id, empresa_id, zona_id, nombre) values
 ('62000000-0000-0000-0000-000000000001', '22000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', 'Faja');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1","role":"authenticated","aal":"aal1"}', true);

-- Caso 1: el cliente guarda las dos zonas de su cámara.
update public.vs_camaras set zonas_conteo = '[[0,0,0.4,1],[0.6,0,1,1]]' where id = '62000000-0000-0000-0000-000000000001';
do $$ begin
 if (select jsonb_array_length(zonas_conteo) from public.vs_camaras where id = '62000000-0000-0000-0000-000000000001') is distinct from 2 then
  raise exception 'Caso 1: el cliente debió poder guardar las zonas de su cámara';
 end if;
end $$;

-- Caso 2: se rechaza un valor que no son exactamente dos zonas.
do $$ begin
 begin
  update public.vs_camaras set zonas_conteo = '[[0,0,0.4,1]]' where id = '62000000-0000-0000-0000-000000000001';
  raise exception 'Caso 2: una sola zona no debió aceptarse';
 exception when check_violation then null;
 end;
 begin
  update public.vs_camaras set zonas_conteo = '{"a":1}' where id = '62000000-0000-0000-0000-000000000001';
  raise exception 'Caso 2: un objeto en lugar de una lista no debió aceptarse';
 exception when check_violation then null;
 end;
end $$;

-- Caso 3: un usuario de otra empresa no ve ni modifica esas zonas.
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c2","role":"authenticated","aal":"aal1"}', true);
update public.vs_camaras set zonas_conteo = '[[0,0,1,0.5],[0,0.5,1,1]]' where id = '62000000-0000-0000-0000-000000000001';
do $$ begin
 if exists (select 1 from public.vs_camaras where id = '62000000-0000-0000-0000-000000000001') then
  raise exception 'Caso 3: un usuario de otra empresa no debe ver la cámara';
 end if;
end $$;

reset role;
do $$ begin
 if (select zonas_conteo from public.vs_camaras where id = '62000000-0000-0000-0000-000000000001') <> '[[0,0,0.4,1],[0.6,0,1,1]]'::jsonb then
  raise exception 'Caso 3: un usuario de otra empresa no debió cambiar las zonas';
 end if;
end $$;

rollback;
