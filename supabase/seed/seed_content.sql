-- Seeded from bundled ContentBundle JSON. Order: species, then protocols.
insert into public.species
    (id, common_name, scientific_name, category, protected_status, traits, reference_photo_names, protocol_ids)
values
    ('loggerhead-sea-turtle','Loggerhead Sea Turtle','Caretta caretta','turtle','protected',
     array['large blocky head','reddish-brown shell','two claws per flipper'],
     array['loggerhead-1'],
     array['loggerhead-injured','loggerhead-nesting','loggerhead-unknown']),
    ('west-indian-manatee','West Indian Manatee','Trichechus manatus','manatee','endangered',
     array['large grey body','paddle-shaped tail','wrinkled snout'],
     array['manatee-1'],
     array['manatee-injured','manatee-unknown']),
    ('staghorn-coral','Staghorn Coral','Acropora cervicornis','coral','endangered',
     array['antler-like branches','amber to brown color'],
     array['staghorn-1'],
     array['staghorn-bleached','staghorn-unknown']),
    ('red-lionfish','Red Lionfish','Pterois volitans','invasive','invasive',
     array['red-white stripes','fan-like venomous spines'],
     array['lionfish-1'],
     array['lionfish-unknown'])
on conflict (id) do update set
    common_name = excluded.common_name, scientific_name = excluded.scientific_name,
    category = excluded.category, protected_status = excluded.protected_status,
    traits = excluded.traits, reference_photo_names = excluded.reference_photo_names,
    protocol_ids = excluded.protocol_ids;

insert into public.response_protocols
    (id, species_id, condition, urgency, dos, donts, contact_name, contact_phone)
values
    ('loggerhead-injured','loggerhead-sea-turtle','injured','urgent',
     array['Keep a safe distance','Note exact location and time','Stay until help arrives if safe'],
     array['Do not touch or move the turtle','Do not push it back into the water','Do not pour water on it'],
     'FWC Wildlife Alert','888-404-3922'),
    ('loggerhead-nesting','loggerhead-sea-turtle','nesting','caution',
     array['Stay well back and quiet','Turn off white lights and flash'],
     array['Do not disturb the nest','Do not shine lights at the turtle'],
     'FWC Wildlife Alert','888-404-3922'),
    ('loggerhead-unknown','loggerhead-sea-turtle','unknown','caution',
     array['Observe from a distance','Log the sighting'],
     array['Do not approach or touch'],
     'FWC Wildlife Alert','888-404-3922'),
    ('manatee-injured','west-indian-manatee','injured','urgent',
     array['Note the location','Watch for boat traffic in the area'],
     array['Do not give it food or water','Do not touch or chase it'],
     'FWC Wildlife Alert','888-404-3922'),
    ('manatee-unknown','west-indian-manatee','unknown','caution',
     array['Observe from a distance','Log the sighting'],
     array['Do not feed','Do not give water'],
     'FWC Wildlife Alert','888-404-3922'),
    ('staghorn-bleached','staghorn-coral','bleached','info',
     array['Photograph the affected area','Record depth and location if known'],
     array['Do not touch or stand on the coral'],
     'FWC Wildlife Alert','888-404-3922'),
    ('staghorn-unknown','staghorn-coral','unknown','info',
     array['Photograph the colony','Log the sighting'],
     array['Do not touch or collect the coral'],
     'FWC Wildlife Alert','888-404-3922'),
    ('lionfish-unknown','red-lionfish','unknown','info',
     array['Log the sighting with location','Report to support removal efforts'],
     array['Do not handle with bare hands (venomous spines)'],
     'FWC Wildlife Alert','888-404-3922')
on conflict (id) do update set
    species_id = excluded.species_id, condition = excluded.condition, urgency = excluded.urgency,
    dos = excluded.dos, donts = excluded.donts,
    contact_name = excluded.contact_name, contact_phone = excluded.contact_phone;

insert into public.content_version (id, version) values (1, 1)
on conflict (id) do nothing;
