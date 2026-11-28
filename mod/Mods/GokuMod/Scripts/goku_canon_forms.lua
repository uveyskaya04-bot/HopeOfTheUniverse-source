-- Claude 2026-11-18 job 1539 / 1539b CANON_FORMS (user 21:59 / 22:15): which forms are CANON, per hero (F1 character family, main.lua familyOf).
--  EDIT HERE (form names = the row names of main.lua Forms / goku_vegeta_data / goku_broly_data). Read once at game start by
--  goku_form_mastery (GokuMod).
--  * canon[hero] = the canon forms of that hero. Every other form of a hero listed here is NON CANON: AYARLAR > OYNANIS > DOVUS
--    'NON CANON FORMS' KAPALI (default) hides it everywhere (T wheel card, Z, F8/F9, Numpad 3, Shenron, photo list) and it cannot be used;
--    ACIK shows every non-canon form and all of them are open at once (no mastery / orb level needed). A hero not listed is untouched.
--  * removed = forms taken out of the game in every mode (like Vegeta Beast / Broly UL / Goku SSB4): card hidden, no list, never usable.
--  * mastery[hero] = form -> mastery table of goku_form_mastery.TABLES (SSJ / SSJ2 / SSJ3 / SSJ4 / SSG / SSB / UI / MUI). Canon forms of a
--    mastery hero without a table (SSB Evolved, Ultra Ego, Beast, Gohan Ultimate) = their current multiplier, one 10-min level.
--    The mastery chain of a hero = its canon forms ordered by power (Base and SSJ open from the start).
--  * shared[fusion] = fusion form -> Goku form: the fusion uses Goku's mastery of that form (level multiplier and ki drain, x the
--    fusion base of job 1538), is open iff Goku's form is open, and time spent in it counts for Goku's form (canon fusion forms only).
--  Lists of 22:15 (user gave the non-canon forms; everything not listed there = canon). Broly: canon list only
--  (no mastery, his unlock / multiplier logic unchanged). Mini Vegeta: removed from the mod (job 1540).
return {
 canon={
  Goku={'Base','SSJ','SSJ2','SSJ3','SSJ4','SSG','SSB','UI','MUI'},
  Vegeta={'VegetaBase','VegetaSSJ','VegetaSSJ2','VegetaSSJ3','VegetaSSJ4','VegetaGod','VegetaBlue','VegetaSSBE','VegetaUltraEgo2'},
  Gohan={'VegetaGohanBase','VegetaGohanSSJ','VegetaGohanSSJ2','VegetaGohanSSJ3','VegetaGohanUltimate','VegetaGohanBeast'},
  Trunks={'VegetaTrunksBase','VegetaTrunksSSJ','VegetaTrunksSSJ2'}, -- CLAUDE 3046 (user 27.11 20:00 'ssj3 trunksu non canon yap'): SSJ3 (AF) non canon
  Black={'BlackBase','BlackSSJ','BlackRose'}, -- CLAUDE 3010 BLACK_CANON (user 27.11 15:24 'canon olan goku black formlari ssj ve rose'): SSJ2 / SSJ3 = non canon
  Gogeta={'VegetaGogetaBase','VegetaGogetaSSJ','VegetaGogetaSSJ2','VegetaGogetaSSJ3','VegetaGogetaSSJ4','VegetaGogetaGod','VegetaGogetaBlue'},
  Vegito={'VegetaVegitoBase','VegetaVegitoSSJ','VegetaVegitoSSJ2','VegetaVegitoSSJ3','VegetaVegitoGod','VegetaVegitoBlue'},
  Kale={'VegetaKaleBase','VegetaKaleSSJ','VegetaKaleBerserk'},
  Caulifla={'VegetaCauliflaBase','VegetaCauliflaSSJ','VegetaCauliflaSSJ2'},
  Kefla={'VegetaKeflaBase','VegetaKeflaSSJ','VegetaKeflaSSJ2'},
  Broly={'BrolyBase','BrolyIkari','BrolySSJ','BrolyFullPowerSSJ'},
 },
 removed={'VegetaVegitoSSJ4B', -- user 22:15: Vegito SSJ4 Blue out of the game (a remembered one comes back as Vegito SSJ3)
  'VegetaMini','VegetaMiniSSJ','VegetaMiniSSJ2','VegetaMiniSSJ3', -- job 1540 (user 22:25 'mini vegetayi moddan tamamen cikar'): Mini Vegeta removed
  'VegetaKeflaRose','VegetaKeflaRose2','VegetaKeflaRose3'}, -- job 1544 (user-approved): Kefla has no Rose FORMS (costumes untouched)
 fallback={MiniVegeta='VegetaBase'}, -- job 1540: a hero whose Base is removed goes to this form (else Goku Base)
 -- CLAUDE 3018 BROLY_MASTERY (user 27.11 17:31-17:33): IKARI no mastery, opens at 500 crystal capacity; SSJ on Goku's SSJ table x the
 --  Ikari cap (heroBase 5e7: A1 x2.5 billion .. A4 x4 billion); FULL POWER SSJ opens when SSJ is mastered (+ the mastered wait), multiplier
 --  unchanged. skip = canon forms kept out of the mastery chain; crystal = forms that keep their crystal-capacity unlock.
 skip={BrolyIkari=true},crystal={BrolyIkari=true,BrolySSJ=true},heroBase={Broly=5e7},
 mastery={
  Goku={SSJ='SSJ',SSJ2='SSJ2',SSJ3='SSJ3',SSJ4='SSJ4',SSG='SSG',SSB='SSB',UI='UI',MUI='MUI'},
  Vegeta={VegetaSSJ='SSJ',VegetaSSJ2='SSJ2',VegetaSSJ3='SSJ3',VegetaSSJ4='SSJ4',VegetaGod='SSG',VegetaBlue='SSB',VegetaSSBE='SSBE',VegetaUltraEgo2='UE'}, -- job 1541: + SSB Evolved / Ultra Ego tables
  Gohan={VegetaGohanSSJ='SSJ',VegetaGohanSSJ2='SSJ2',VegetaGohanSSJ3='SSJ3',VegetaGohanUltimate='ULTIMATE',VegetaGohanBeast='BEAST'}, -- job 1541: + Ultimate / Beast tables
  -- job 1546 (user: 'form ustalik seviyeleri ayni ama karakter gidisatlari farkli'): same tables, own progress, own base (all x1)
  Trunks={VegetaTrunksSSJ='SSJ',VegetaTrunksSSJ2='SSJ2'}, -- CLAUDE 3046: SSJ3 (AF) out of the mastery chain (non canon)
  Black={BlackSSJ='SSJ',BlackRose='SSB'}, -- Rose = Black's Blue slot (same power x5e7); CLAUDE 3010: chain Base > SSJ > Rose
  Kale={VegetaKaleSSJ='SSJ',VegetaKaleBerserk='SSJ3'}, -- job 1547 (user-approved): Berserk on the SSJ3 table (x200 / x300 / x400, SSJ3 ki rates)
  Caulifla={VegetaCauliflaSSJ='SSJ',VegetaCauliflaSSJ2='SSJ2'},
  Broly={BrolySSJ='SSJ',BrolyFullPowerSSJ='FPSSJ'}, -- CLAUDE 3018; CLAUDE 3020: FULL POWER SSJ grades
 },
 shared={
  Gogeta={VegetaGogetaBase='Base',VegetaGogetaSSJ='SSJ',VegetaGogetaSSJ2='SSJ2',VegetaGogetaSSJ3='SSJ3',VegetaGogetaSSJ4='SSJ4',VegetaGogetaGod='SSG',VegetaGogetaBlue='SSB'},
  Vegito={VegetaVegitoBase='Base',VegetaVegitoSSJ='SSJ',VegetaVegitoSSJ2='SSJ2',VegetaVegitoSSJ3='SSJ3',VegetaVegitoGod='SSG',VegetaVegitoBlue='SSB'},
  Kefla={VegetaKeflaBase='VegetaCauliflaBase',VegetaKeflaSSJ='VegetaCauliflaSSJ',VegetaKeflaSSJ2='VegetaCauliflaSSJ2'}, -- job 1546 (user): Kefla uses CAULIFLA's progress / unlocks (Gogeta / Vegito stay on Goku)
 },
}
