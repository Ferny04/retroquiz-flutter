-- Generado por dart run tool/generate_question_migration.dart
-- Fuente: lib/data/official_questions.dart
begin;

set local standard_conforming_strings = on;

create table public.questions_music (
  id text primary key check (id ~ '^[0-9]{3}$' and id between '001' and '030'),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.questions_music enable row level security;
revoke all on public.questions_music from public, anon, authenticated;
grant select on public.questions_music to authenticated;
create policy "Read questions" on public.questions_music
  for select to authenticated using (true);

insert into public.questions_music (id, question_text, options, correct_answer_index)
values
  ('001', '¿Cuál es el álbum más vendido de todos los tiempos en la historia de la música?', array['Back in Black (AC/DC)', 'Thriller (Michael Jackson)', 'The Dark Side of the Moon (Pink Floyd)', 'Rumours (Fleetwood Mac)'], 1),
  ('002', '¿Qué artista lanzó el álbum súper ventas "Un Verano Sin Ti" en 2022?', array['Bad Bunny', 'Rauw Alejandro', 'J Balvin', 'Ozuna'], 0),
  ('003', '¿Quién era el carismático cantante principal de la banda británica Queen?', array['David Bowie', 'Robert Plant', 'Freddie Mercury', 'Elton John'], 2),
  ('004', '¿Qué artista estadounidense batió récords históricos con su gira "The Eras Tour"?', array['Katy Perry', 'Ariana Grande', 'Beyoncé', 'Taylor Swift'], 3),
  ('005', '¿De qué banda de grunge es la famosa canción "Smells Like Teen Spirit"?', array['Pearl Jam', 'Nirvana', 'Soundgarden', 'Alice in Chains'], 1),
  ('006', '¿Qué cantante canadiense interpretó el éxito global "Blinding Lights"?', array['The Weeknd', 'Drake', 'Justin Bieber', 'Shawn Mendes'], 0),
  ('007', '¿Qué grupo sueco de pop ganó Eurovisión 1974 con la canción "Waterloo"?', array['ABBA', 'Roxette', 'Ace of Base', 'Europe'], 0),
  ('008', '¿Qué duo francés de música electrónica anunció su separación en 2021 tras éxitos como "Get Lucky"?', array['Justice', 'Air', 'Daft Punk', 'M83'], 2),
  ('009', '¿Qué banda de rock británica lanzó el icónico álbum "Abbey Road" en 1969?', array['The Rolling Stones', 'The Beatles', 'The Who', 'The Kinks'], 1),
  ('010', '¿Qué artista española lanzó el aclamado álbum experimental "MOTOMAMI" en 2022?', array['Aitana', 'Bad Gyal', 'Rosalía', 'Lola Índigo'], 2),
  ('011', '¿Quién cantó el éxito atemporal de los 80 "Like a Virgin"?', array['Cyndi Lauper', 'Madonna', 'Whitney Houston', 'Cher'], 1),
  ('012', '¿Qué banda liderada por Chris Martin lanzó temas globales como "Viva La Vida" y "Yellow"?', array['Coldplay', 'Imagine Dragons', 'Maroon 5', 'OneRepublic'], 0),
  ('013', '¿Qué artista colombiana interpretó el tema oficial del Mundial de 2010, "Waka Waka"?', array['Karol G', 'Anitta', 'Jennifer Lopez', 'Shakira'], 3),
  ('014', '¿Qué banda de rock lanzó la icónica canción "Sweet Child O'' Mine" en 1987?', array['Bon Jovi', 'Guns N'' Roses', 'Aerosmith', 'Metallica'], 1),
  ('015', '¿Qué joven artista estadounidense ganó el Óscar a Mejor Canción por "Bad Guy" y temas de películas?', array['Olivia Rodrigo', 'Billie Eilish', 'Sabrina Carpenter', 'Lorde'], 1),
  ('016', '¿Quién cantó la memorable versión de "I Will Always Love You" para la película El Guardaespaldas?', array['Celine Dion', 'Whitney Houston', 'Mariah Carey', 'Tina Turner'], 1),
  ('017', '¿Qué rapero estadounidense protagonizó el aclamado show del descanso del Super Bowl 2025 y lanzó "Not Like Us"?', array['J. Cole', 'Kendrick Lamar', 'Travis Scott', 'Kanye West'], 1),
  ('018', '¿Qué artista puertorriqueño es considerado el "Rey del Reguetón" tras lanzar "Gasolina" en 2004?', array['Don Omar', 'Wisin', 'Daddy Yankee', 'Nicky Jam'], 2),
  ('019', '¿Quién es el recordado líder y vocalista argentino de la banda Soda Stereo?', array['Charly García', 'Gustavo Cerati', 'Fito Páez', 'Andrés Calamaro'], 1),
  ('020', '¿Qué artista británica conquistó las listas globales con hits como "Levitating" y "Don''t Start Now"?', array['Dua Lipa', 'Ellie Goulding', 'Rita Ora', 'Jessie J'], 0),
  ('021', '¿En qué álbum de la banda U2 se incluyó el clásico "With or Without You"?', array['War', 'Achtung Baby', 'The Joshua Tree', 'All That You Can''t Leave Behind'], 2),
  ('022', '¿Qué artista mexicana fue la primera mujer latina en encabezar la lista Billboard Hot 100 con "Ella Baila Sola"?', array['Natanael Cano', 'Peso Pluma', 'Junior H', 'Fuerza Regida'], 1),
  ('023', '¿Qué artista pop es famosa por éxitos como "Bad Romance", "Poker Face" y su actuación en A Star Is Born?', array['Britney Spears', 'Christina Aguilera', 'Lady Gaga', 'Rihanna'], 2),
  ('024', '¿Qué banda de numetal lanzó el mítico álbum de debut "Hybrid Theory" en el año 2000?', array['Linkin Park', 'Limp Bizkit', 'System of a Down', 'Slipknot'], 0),
  ('025', '¿Qué cantante colombiana hizo historia con su álbum "Mañana Será Bonito" ganando el Grammy a Mejor Álbum Latino?', array['Becky G', 'Karol G', 'Natti Natasha', 'Greeicy'], 1),
  ('026', '¿Qué banda virtual creada por Damon Albarn y Jamie Hewlett popularizó "Feel Good Inc."?', array['Daft Punk', 'The Prodigy', 'Gorillaz', 'Massive Attack'], 2),
  ('027', '¿Qué cantante estadounidense ha cosechado innumerables éxitos con temas como "Uptown Funk" y "24K Magic"?', array['Justin Timberlake', 'Usher', 'Chris Brown', 'Bruno Mars'], 3),
  ('028', '¿Qué banda británica de synth-pop lanzó "Enjoy the Silence" en su álbum Violator (1990)?', array['Pet Shop Boys', 'Depeche Mode', 'New Order', 'The Cure'], 1),
  ('029', '¿Qué artista barbadense actuó embarazada en el Super Bowl 2023 tras triunfar con éxitos como "Umbrella"?', array['Rihanna', 'Beyoncé', 'Ciara', 'Alicia Keys'], 0),
  ('030', '¿En qué año se celebró el multitudinario concierto benéfico Live Aid en Londres y Filadelfia?', array['1981', '1985', '1989', '1991'], 1)
on conflict (id) do nothing;

create table public.questions_gaming (
  id text primary key check (id ~ '^[0-9]{3}$' and id between '031' and '060'),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.questions_gaming enable row level security;
revoke all on public.questions_gaming from public, anon, authenticated;
grant select on public.questions_gaming to authenticated;
create policy "Read questions" on public.questions_gaming
  for select to authenticated using (true);

insert into public.questions_gaming (id, question_text, options, correct_answer_index)
values
  ('031', '¿Cuál es la mascota oficial de Nintendo?', array['Link', 'Mario', 'Donkey Kong', 'Pikachu'], 1),
  ('032', '¿De qué color es el fantasma Blinky en Pac-Man?', array['Azul', 'Rojo', 'Rosa', 'Naranja'], 1),
  ('033', '¿En qué año se lanzó la consola SEGA Genesis / Mega Drive en Japón?', array['1985', '1988', '1991', '1994'], 1),
  ('034', '¿Quién es el protagonista de The Legend of Zelda?', array['Zelda', 'Link', 'Ganon', 'Tingle'], 1),
  ('035', '¿Quién creó Tetris en la Unión Soviética?', array['Shigeru Miyamoto', 'Alexey Pajitnov', 'Hideo Kojima', 'John Carmack'], 1),
  ('036', '¿En qué año debutó Sonic the Hedgehog?', array['1989', '1991', '1993', '1995'], 1),
  ('037', '¿Qué consola portátil lanzó Nintendo en 1989?', array['Game Boy', 'Game Gear', 'Atari Lynx', 'WonderSwan'], 0),
  ('038', '¿Qué personaje realiza el "Hadoken" en Street Fighter?', array['Ken', 'Ryu', 'Guile', 'Dhalsim'], 1),
  ('039', '¿Qué estudio desarrolló el videojuego DOOM (1993)?', array['Epic Games', 'id Software', 'Valve', 'Electronic Arts'], 1),
  ('040', '¿Quién es la protagonista de Tomb Raider?', array['Samus Aran', 'Lara Croft', 'Jill Valentine', 'Bayonetta'], 1),
  ('041', '¿Qué empresa malvada crea el Virus-T en Resident Evil?', array['Abstergo', 'Umbrella Corporation', 'Aperture Science', 'Shinra'], 1),
  ('042', '¿Cuál es el número de Pokédex de Pikachu?', array['001', '025', '150', '007'], 1),
  ('043', '¿Quién dirigió Metal Gear Solid (1998)?', array['Shinji Mikami', 'Hideo Kojima', 'Hideki Kamiya', 'Tetsuya Nomura'], 1),
  ('044', '¿Cómo se llamaba inicialmente Mario en Donkey Kong (1981)?', array['Mr. Video', 'Jumpman', 'Carpenter', 'Luigi'], 1),
  ('045', '¿Qué caparazón persigue al 1.º en Super Mario Kart?', array['Verde', 'Azul', 'Rojo', 'Dorado'], 1),
  ('046', '¿Qué creador de videojuegos lanzó The Sims en el 2000?', array['Peter Molyneux', 'Will Wright', 'Sid Meier', 'John Romero'], 1),
  ('047', '¿En qué año debutó Mortal Kombat en arcades?', array['1990', '1992', '1994', '1996'], 1),
  ('048', '¿Qué fruta recolecta Crash Bandicoot?', array['Manzana', 'Fruta Wumpa', 'Mango', 'Melocotón'], 1),
  ('049', '¿En qué año se lanzó Final Fantasy VII para PlayStation?', array['1995', '1997', '1999', '2001'], 1),
  ('050', '¿Quién es la protagonista de la saga Metroid?', array['Bayonetta', 'Samus Aran', 'Joanna Dark', 'Alyx Vance'], 1),
  ('051', '¿En qué consola debutó el periférico NES Zapper en 1985?', array['SNES', 'NES', 'Atari 2600', 'Master System'], 1),
  ('052', '¿Cuál es la designación numérica del Master Chief en Halo?', array['007', '117', '101', '777'], 1),
  ('053', '¿Qué IA actúa como antagonista en Portal (2007)?', array['SHODAN', 'GLaDOS', 'HAL 9000', 'Cortana'], 1),
  ('054', '¿Cómo se conoce a Mega Man en Japón?', array['Metal Man', 'Rockman', 'Blue Bomber', 'Astro Boy'], 1),
  ('055', '¿Qué juego ganó el Game of the Year (GOTY) en The Game Awards 2024?', array['Black Myth: Wukong', 'Astro Bot', 'Final Fantasy VII Rebirth', 'Metaphor: ReFantazio'], 1),
  ('056', '¿Qué arma blanca cuerpo a cuerpo usa Gordon Freeman en Half-Life?', array['Machete', 'Palanca de hierro', 'Cuchillo', 'Hacha'], 1),
  ('057', '¿Qué mascota de dragón púrpura nació en PlayStation en 1998?', array['Yoshi', 'Spyro', 'Charizard', 'Ridley'], 1),
  ('058', '¿Cómo se llama la mascota rubia sonriente de Fallout?', array['Pip-Boy', 'Vault Boy', 'Mr. Handy', 'Nuka Boy'], 1),
  ('059', '¿En qué año se lanzó la consola Nintendo Wii?', array['2004', '2006', '2008', '2010'], 1),
  ('060', '¿Qué juego de rol postapocalíptico lanzó Bethesda en 2015?', array['Skyrim', 'Fallout 4', 'Starfield', 'Cyberpunk 2077'], 1)
on conflict (id) do nothing;

create table public.questions_cinema (
  id text primary key check (id ~ '^[0-9]{3}$' and id between '061' and '090'),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.questions_cinema enable row level security;
revoke all on public.questions_cinema from public, anon, authenticated;
grant select on public.questions_cinema to authenticated;
create policy "Read questions" on public.questions_cinema
  for select to authenticated using (true);

insert into public.questions_cinema (id, question_text, options, correct_answer_index)
values
  ('061', '¿A qué velocidad viaja el DeLorean en Volver al Futuro?', array['60 mph', '88 mph', '100 mph', '120 mph'], 1),
  ('062', '¿Cómo se llama el droide astromecánico azul y blanco de Star Wars?', array['C-3PO', 'R2-D2', 'BB-8', 'K-2SO'], 1),
  ('063', '¿Qué regla NUNCA se debe romper tras medianoche con un Mogwai?', array['Mojarlo', 'Darle de comer', 'Exponerlo al sol', 'Tocarlo'], 1),
  ('064', '¿De qué está compuesto el villano T-1000 en Terminator 2?', array['Titanio', 'Metal líquido', 'Adamantium', 'Vibranium'], 1),
  ('065', '¿Qué comida gigante cobra vida al final de Cazafantasmas (1984)?', array['Malvavisco Stay Puft', 'Dona gigante', 'Perro caliente', 'Pizza'], 0),
  ('066', '¿Quién dirigió Jurassic Park (1993)?', array['George Lucas', 'Steven Spielberg', 'James Cameron', 'Ridley Scott'], 1),
  ('067', '¿De quién es el tesoro que buscan en Los Goonies (1985)?', array['Barbanegra', 'Willy el Tuerto', 'Jack Sparrow', 'Capitán Hook'], 1),
  ('068', '¿En qué edificio transcurre Duro de Matar (Die Hard)?', array['Empire State', 'Nakatomi Plaza', 'Chrysler Building', 'Willis Tower'], 1),
  ('069', '¿Con qué patada gana Daniel LaRusso en Karate Kid (1984)?', array['Patada del dragón', 'Patada de la grulla', 'Patada giratoria', 'Patada voladora'], 1),
  ('070', '¿Qué actor interpretó a Beetlejuice en 1988?', array['Jack Nicholson', 'Michael Keaton', 'Jim Carrey', 'Bill Murray'], 1),
  ('071', '¿De qué color es la píldora que toma Neo en The Matrix?', array['Azul', 'Roja', 'Verde', 'Amarilla'], 1),
  ('072', '¿Cuál es el dulce favorito de E.T.?', array['M&M''s', 'Reese''s Pieces', 'Skittles', 'Snickers'], 1),
  ('073', '¿En qué ciudad patrulla RoboCop (1987)?', array['Detroit', 'Nueva York', 'Chicago', 'Los Ángeles'], 0),
  ('074', '¿Qué actor interpretó a Hannibal Lecter en El Silencio de los Inocentes?', array['Al Pacino', 'Anthony Hopkins', 'Robert De Niro', 'Jack Nicholson'], 1),
  ('075', '¿En qué año transcurre la historia original de Blade Runner?', array['2015', '2019', '2025', '2049'], 1),
  ('076', '¿Cómo se llama la nave de Han Solo y Chewbacca?', array['Enterprise', 'Halcón Milenario', 'Caza X-Wing', 'Slave I'], 1),
  ('077', '¿Qué película ganó el Óscar a Mejor Película en 2024?', array['Barbie', 'Oppenheimer', 'Poor Things', 'Killers of the Flower Moon'], 1),
  ('078', '¿Quién es el villano principal en El Rey León (1994)?', array['Mufasa', 'Scar', 'Jafar', 'Gaston'], 1),
  ('079', '¿Qué actriz dio vida a Ellen Ripley en Alien?', array['Sigourney Weaver', 'Linda Hamilton', 'Jamie Lee Curtis', 'Jodie Foster'], 0),
  ('080', '¿En qué trabajo trabajaba Stanley Ipkiss en La Máscara?', array['Contador', 'Cajero de banco', 'Periodista', 'Taxista'], 1),
  ('081', '¿Qué película slasher de 1996 popularizó al asesino Ghostface?', array['Halloween', 'Scream', 'Viernes 13', 'Chucky'], 1),
  ('082', '¿A qué animal le tiene fobia Indiana Jones?', array['Arañas', 'Serpientes', 'Ratas', 'Murciélagos'], 1),
  ('083', '¿Quién dirigió la película Pulp Fiction (1994)?', array['Martin Scorsese', 'Quentin Tarantino', 'Christopher Nolan', 'David Fincher'], 1),
  ('084', '¿Cómo se llama el villano con guante de cuchillas en Pesadilla en la Calle del Infierno?', array['Jason Voorhees', 'Freddy Krueger', 'Michael Myers', 'Leatherface'], 1),
  ('085', '¿Qué objeto encuentra el productor Jack Woltz en su cama en El Padrino?', array['Una nota', 'Cabeza de caballo', 'Una pistola', 'Un pez'], 1),
  ('086', '¿Quién prestó su voz al Genio en el clásico animado Aladdín (1992)?', array['Jim Carrey', 'Robin Williams', 'Eddie Murphy', 'Tom Hanks'], 1),
  ('087', '¿Cómo se llama el detective de Eddie Murphy en Un detective en Beverly Hills?', array['James Carter', 'Axel Foley', 'Marcus Burnett', 'John McClane'], 1),
  ('088', '¿Quién interpreta al Quinto Elemento en la película de 1997?', array['Leeloo', 'Korben', 'Ruby', 'Zorg'], 0),
  ('089', '¿Qué auto conducía Michael Knight en El Auto Increíble?', array['Mustang', 'Pontiac Trans Am', 'Corvette', 'Camaro'], 1),
  ('090', '¿En qué pueblo transcurre El día de la marmota (1993)?', array['Punxsutawney', 'Pittsburgh', 'Scranton', 'Philadelphia'], 0)
on conflict (id) do nothing;

create table public.questions_history (
  id text primary key check (id ~ '^[0-9]{3}$' and id between '091' and '120'),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.questions_history enable row level security;
revoke all on public.questions_history from public, anon, authenticated;
grant select on public.questions_history to authenticated;
create policy "Read questions" on public.questions_history
  for select to authenticated using (true);

insert into public.questions_history (id, question_text, options, correct_answer_index)
values
  ('091', '¿En qué año llegó Cristóbal Colón a América?', array['1488', '1492', '1502', '1519'], 1),
  ('092', '¿Qué líder romano fue asesinado en las Idus de Marzo del 44 a.C.?', array['Augusto', 'Julio César', 'Marco Antonio', 'Nerón'], 1),
  ('093', '¿En qué año comenzó la Primera Guerra Mundial?', array['1914', '1918', '1939', '1945'], 0),
  ('094', '¿En qué año estalló la Revolución Francesa?', array['1776', '1789', '1804', '1815'], 1),
  ('095', '¿Qué civilización antigua desarrolló la escritura cuneiforme?', array['Egipcia', 'Sumeria', 'Fenicia', 'Griega'], 1),
  ('096', '¿En qué año cayó el Muro de Berlín?', array['1985', '1989', '1991', '1995'], 1),
  ('097', '¿Quién pintó la Mona Lisa?', array['Miguel Ángel', 'Leonardo da Vinci', 'Rafael', 'Donatello'], 1),
  ('098', '¿En qué año tuvo lugar el Desembarco de Normandía (Día D)?', array['1942', '1944', '1945', '1948'], 1),
  ('099', '¿Quién fue el primer ser humano en pisar la Luna en 1969?', array['Buzz Aldrin', 'Neil Armstrong', 'Yuri Gagarin', 'Michael Collins'], 1),
  ('100', '¿En qué año se firmó la Declaración de Independencia de EE. UU.?', array['1770', '1776', '1789', '1800'], 1),
  ('101', '¿En qué año se coronó Napoleón Bonaparte como Emperador?', array['1799', '1804', '1812', '1815'], 1),
  ('102', '¿En qué año ocurrió la Revolución Rusa?', array['1905', '1917', '1923', '1939'], 1),
  ('103', '¿Qué templo de la Acrópolis de Atenas está dedicado a Atenea?', array['Panteón', 'Partenón', 'Erecteón', 'Templo de Artemisa'], 1),
  ('104', '¿Qué científica ganó dos Premios Nobel en Física y Química?', array['Rosalind Franklin', 'Marie Curie', 'Lise Meitner', 'Ada Lovelace'], 1),
  ('105', '¿En qué año se firmó el Tratado de Versalles?', array['1914', '1919', '1925', '1939'], 1),
  ('106', '¿En qué año ocurrió el accidente nuclear de Chernóbil?', array['1979', '1986', '1991', '2011'], 1),
  ('107', '¿Qué cultura construyó Tenochtitlan en el lago de Texcoco?', array['Maya', 'Mexica / Azteca', 'Inca', 'Zapoteca'], 1),
  ('108', '¿Quién inventó la imprenta de tipos móviles en Europa h. 1440?', array['Johannes Gutenberg', 'Thomas Edison', 'James Watt', 'Alexander Graham Bell'], 0),
  ('109', '¿En qué año se hundió el Titanic?', array['1905', '1912', '1918', '1923'], 1),
  ('110', '¿En qué año se firmó el Tratado de Tordesillas?', array['1492', '1494', '1500', '1512'], 1),
  ('111', '¿Quién fue Juana de Arco?', array['Reina de España', 'Heroína francesa', 'Emperatriz rusa', 'Filosofa griega'], 1),
  ('112', '¿En qué año ocurrió la Crisis de los Misiles en Cuba?', array['1959', '1962', '1968', '1973'], 1),
  ('113', '¿Qué rey macedonio conquistó hasta la India en el s. IV a.C.?', array['Filipo II', 'Alejandro Magno', 'Pericles', 'Leonidas'], 1),
  ('114', '¿Qué ataque aéreo motivó la entrada de EE. UU. a la 2.ª Guerra Mundial en 1941?', array['Pearl Harbor', 'Batalla de Midway', 'Bombardeo de Londres', 'Operación Barbarroja'], 0),
  ('115', '¿Quién fue liberado en 1990 y se convirtió en presidente de Sudáfrica en 1994?', array['Kofi Annan', 'Nelson Mandela', 'Desmond Tutu', 'Robert Mugabe'], 1),
  ('116', '¿En qué año cayó la ciudad de Constantinopla marcando el fin del Imperio Bizantino?', array['1450', '1453', '1492', '1517'], 1),
  ('117', '¿Qué líder soviético impulsó las reformas de la Perestroika en los años 80?', array['Nikita Jrushchov', 'Mijaíl Gorbachov', 'Leonid Brézhnev', 'Boris Yeltsin'], 1),
  ('118', '¿En qué año finalizó la Segunda Guerra Mundial?', array['1943', '1945', '1948', '1950'], 1),
  ('119', '¿Quién fue el primer presidente de los Estados Unidos?', array['Thomas Jefferson', 'George Washington', 'Abraham Lincoln', 'Benjamin Franklin'], 1),
  ('120', '¿En qué año comenzó la Guerra Civil Española?', array['1931', '1936', '1939', '1941'], 1)
on conflict (id) do nothing;

create table public.questions_science (
  id text primary key check (id ~ '^[0-9]{3}$' and id between '121' and '150'),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.questions_science enable row level security;
revoke all on public.questions_science from public, anon, authenticated;
grant select on public.questions_science to authenticated;
create policy "Read questions" on public.questions_science
  for select to authenticated using (true);

insert into public.questions_science (id, question_text, options, correct_answer_index)
values
  ('121', '¿Cuál es el símbolo químico del Oro?', array['Ag', 'Au', 'Fe', 'Cu'], 1),
  ('122', '¿Qué planeta es conocido como el Planeta Rojo?', array['Venus', 'Marte', 'Júpiter', 'Saturno'], 1),
  ('123', '¿Cuál es el hueso más largo del cuerpo humano?', array['Fióbula', 'Fémur', 'Húmero', 'Tibia'], 1),
  ('124', '¿En qué año descubrió Alexander Fleming la Penicilina?', array['1918', '1928', '1938', '1945'], 1),
  ('125', '¿Cuál es el gas más abundante en la atmósfera terrestre?', array['Oxígeno', 'Nitrógeno', 'Dióxido de carbono', 'Argón'], 1),
  ('126', '¿Qué velocidad alcanza la luz en el vacío aproximadamente?', array['150,000 km/s', '300,000 km/s', '500,000 km/s', '1,000,000 km/s'], 1),
  ('127', '¿Cuál es el metal más denso conocido?', array['Plomo', 'Osmio', 'Platino', 'Mercurio'], 1),
  ('128', '¿Qué partícula subatómica tiene carga eléctrica negativa?', array['Protón', 'Electrón', 'Neutrón', 'Fotón'], 1),
  ('129', '¿Quién propuso la Teoría de la Evolución por Selección Natural?', array['Gregor Mendel', 'Charles Darwin', 'Louis Pasteur', 'Jean-Baptiste Lamarck'], 1),
  ('130', '¿Cuál es el valor del pH del agua pura neutra a 25 °C?', array['5', '7', '9', '14'], 1),
  ('131', '¿Qué instrumento mide la presión atmosférica?', array['Termómetro', 'Barómetro', 'Anemómetro', 'Higrómetro'], 1),
  ('132', '¿Qué organelo celular produce ATP mediante respiración celular?', array['Núcleo', 'Mitocondria', 'Ribosoma', 'Aparato de Golgi'], 1),
  ('133', '¿En qué año descubrió James Chadwick el neutrón?', array['1920', '1932', '1945', '1950'], 1),
  ('134', '¿Cuál es la fórmula química del metano?', array['CO2', 'CH4', 'NH3', 'C2H6'], 1),
  ('135', '¿Qué científico formuló las leyes del movimiento e hidrostática/gravedad universal en 1687?', array['Galileo Galilei', 'Isaac Newton', 'Johannes Kepler', 'René Descartes'], 1),
  ('136', '¿Cuál es el animal más grande del planeta Tierra?', array['Elefante africano', 'Ballena azul', 'Tiburón ballena', 'Calamar gigante'], 1),
  ('137', '¿En qué año se descifró el primer borrador del Genoma Humano?', array['1990', '2000', '2010', '2015'], 1),
  ('138', '¿Cuál es el grupo sanguíneo considerado donante universal?', array['A positivo', 'O negativo', 'AB positivo', 'B negativo'], 1),
  ('139', '¿Qué vitamina sintetiza la piel al exponerse a la luz solar?', array['Vitamina A', 'Vitamina D', 'Vitamina C', 'Vitamina K'], 1),
  ('140', '¿En qué año se descubrió la estructura de doble hélice del ADN?', array['1945', '1953', '1962', '1970'], 1),
  ('141', '¿Cuál es la unidad fundamental de la intensidad de corriente eléctrica?', array['Voltio', 'Amperio', 'Ohmio', 'Vatio'], 1),
  ('142', '¿Qué gas de efecto invernadero eliminan las plantas durante la fotosíntesis?', array['Metano', 'Dióxido de carbono', 'Monóxido de carbono', 'Ozono'], 1),
  ('143', '¿Qué científico descubrió los rayos X en 1895?', array['Henri Becquerel', 'Wilhelm Röntgen', 'Max Planck', 'Ernest Rutherford'], 1),
  ('144', '¿Cuál es la temperatura equivalente al cero absoluto en escala Celsius?', array['0 °C', '-273.15 °C', '-100 °C', '-459.67 °C'], 1),
  ('145', '¿Qué vacuna fue desarrollada por Jonas Salk en 1953?', array['Vacuna contra la rabia', 'Vacuna contra la poliomielitis', 'Vacuna contra la viruela', 'Vacuna contra el sarampión'], 1),
  ('146', '¿Qué galaxia es la vecina espiral más cercana a la Vía Láctea?', array['Galaxia del Triángulo', 'Andrómeda', 'Nube de Magallanes', 'Galaxia Sombrero'], 1),
  ('147', '¿Cuál es la fórmula química del peróxido de hidrógeno?', array['H2O', 'H2O2', 'HO2', 'H3O'], 1),
  ('148', '¿Qué tipo de ondas se utilizan en la tecnología Wi-Fi y microondas?', array['Ondas sonoras', 'Ondas de radio / electromagnéticas', 'Rayos gamma', 'Ultrasonidos'], 1),
  ('149', '¿Qué mineral es el más duro según la escala de Mohs?', array['Corindón', 'Diamante', 'Cuarzo', 'Topacio'], 1),
  ('150', '¿Qué telescopio espacial de la NASA sustituyó al Hubble en 2021?', array['Kepler', 'James Webb', 'Spitzer', 'Chandra'], 1)
on conflict (id) do nothing;

create table public.questions_geography (
  id text primary key check (id ~ '^[0-9]{3}$' and id between '151' and '180'),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.questions_geography enable row level security;
revoke all on public.questions_geography from public, anon, authenticated;
grant select on public.questions_geography to authenticated;
create policy "Read questions" on public.questions_geography
  for select to authenticated using (true);

insert into public.questions_geography (id, question_text, options, correct_answer_index)
values
  ('151', '¿Cuál es el río más largo del mundo?', array['Nilo', 'Amazonas', 'Misisipi', 'Yangtze'], 1),
  ('152', '¿En qué país se ubica la Torre Eiffel?', array['Italia', 'Francia', 'Alemania', 'España'], 1),
  ('153', '¿Cuál es la cordillera montañosa más alta de la Tierra?', array['Andes', 'Himalaya', 'Alpes', 'Rocosas'], 1),
  ('154', '¿Qué país del sudeste asiático posee más de 17,000 islas?', array['Filipinas', 'Indonesia', 'Malasia', 'Tailandia'], 1),
  ('155', '¿Cuál es el desierto cálido más grande del mundo?', array['Gobi', 'Sahara', 'Atacama', 'Kalahari'], 1),
  ('156', '¿En qué ciudad italiana se transita por canales en góndolas?', array['Florencia', 'Venecia', 'Nápoles', 'Milán'], 1),
  ('157', '¿Cuál es la capital de Japón?', array['Kioto', 'Tokio', 'Osaka', 'Yokohama'], 1),
  ('158', '¿Cuál es el país más grande del mundo por superficie?', array['Canadá', 'Rusia', 'China', 'Estados Unidos'], 1),
  ('159', '¿Qué lago navegable se sitúa entre Perú y Bolivia?', array['Victoria', 'Titicaca', 'Baikal', 'Superior'], 1),
  ('160', '¿Cuál es la capital oficial de Australia?', array['Sídney', 'Canberra', 'Melbourne', 'Brisbane'], 1),
  ('161', '¿En qué país están las ruinas de Machu Picchu?', array['Colombia', 'Perú', 'Ecuador', 'Chile'], 1),
  ('162', '¿Cuál es el salto de agua más alto del mundo?', array['Niágara', 'Salto Ángel', 'Iguazú', 'Victoria'], 1),
  ('163', '¿En qué océano se encuentra la Fosa de las Marianas?', array['Atlántico', 'Pacífico', 'Índico', 'Ártico'], 1),
  ('164', '¿Cuál es la capital de Argentina?', array['Córdoba', 'Buenos Aires', 'Rosario', 'Mendoza'], 1),
  ('165', '¿En qué país está el Taj Mahal?', array['Pakistán', 'India', 'Nepal', 'Bangladés'], 1),
  ('166', '¿Qué estrecho separa España de Marruecos?', array['Bósforo', 'Gibraltar', 'Bering', 'Magallanes'], 1),
  ('167', '¿En qué país están las tres Pirámides de Guiza?', array['Túnez', 'Egipto', 'Marruecos', 'Argelia'], 1),
  ('168', '¿Cuál es la capital de España?', array['Barcelona', 'Madrid', 'Sevilla', 'Valencia'], 1),
  ('169', '¿Cuál es la isla más grande del mundo (no continente)?', array['Islandia', 'Groenlandia', 'Madagascar', 'Borneo'], 1),
  ('170', '¿Qué río navegable es el más largo de Europa?', array['Danubio', 'Volga', 'Rin', 'Sena'], 1),
  ('171', '¿Qué capital europea está dividida por el Danubio en Buda y Pest?', array['Praga', 'Budapest', 'Viena', 'Varsovia'], 1),
  ('172', '¿Qué canal interoceánico fue inaugurado en 1914 en América Central?', array['Suez', 'Panamá', 'Kiel', 'Corinto'], 1),
  ('173', '¿Cuál es la capital de Canadá?', array['Toronto', 'Ottawa', 'Vancouver', 'Montreal'], 1),
  ('174', '¿En qué país está el desierto de Atacama?', array['Perú', 'Chile', 'Bolivia', 'Argentina'], 1),
  ('175', '¿Cuál es el estado más pequeño del mundo por población y superficie?', array['Mónaco', 'Ciudad del Vaticano', 'San Marino', 'Liechtenstein'], 1),
  ('176', '¿Cuál es la capital de Cuba?', array['Santiago', 'La Habana', 'Camagüey', 'Varadero'], 1),
  ('177', '¿Qué monte o volcán activo es el pico más alto de Japón?', array['Krakatoa', 'Monte Fuji', 'Etna', 'Vesubio'], 1),
  ('178', '¿En qué estado de los EE. UU. está el Gran Cañón del Colorado?', array['Nevada', 'Arizona', 'Utah', 'Nuevo México'], 1),
  ('179', '¿Cuál es la capital de los Países Bajos?', array['Rotterdam', 'Ámsterdam', 'La Haya', 'Utrecht'], 1),
  ('180', '¿Qué famoso puente colgante rojo anaranjado está en San Francisco?', array['Brooklyn Bridge', 'Golden Gate', 'Tower Bridge', 'Bay Bridge'], 1)
on conflict (id) do nothing;

create view public.question_bank with (security_invoker = true) as
select id, 'Música'::text as category, question_text, options, correct_answer_index
from public.questions_music
union all
select id, 'Videojuegos'::text as category, question_text, options, correct_answer_index
from public.questions_gaming
union all
select id, 'Cine'::text as category, question_text, options, correct_answer_index
from public.questions_cinema
union all
select id, 'Historia'::text as category, question_text, options, correct_answer_index
from public.questions_history
union all
select id, 'Ciencias'::text as category, question_text, options, correct_answer_index
from public.questions_science
union all
select id, 'Geografía'::text as category, question_text, options, correct_answer_index
from public.questions_geography;

revoke all on public.question_bank from public, anon, authenticated;
grant select on public.question_bank to authenticated;

commit;
