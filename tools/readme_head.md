# GDL library for Archicad · Библиотека GDL-объектов

**RU.** Бесплатные параметрические GDL-объекты для Archicad 26+: опоры трубопроводов и узлы КМ, армирование КЖ, ливневые лотки, трубопроводная арматура, оборудование. Автор — [ml4nk.asia](https://ml4nk.asia).

**EN.** Free parametric GDL objects for Archicad 26+: pipe supports and steel details, RC reinforcement, drainage channels, pipe valves, equipment. Author — [ml4nk.asia](https://ml4nk.asia).

## Скачать · Download

| Комплект / Package | Ссылка / Link |
|---|---|
| Вся библиотека / Full library | [gdl-library-full.zip](https://github.com/ml4nk/gdl-library/releases/latest/download/gdl-library-full.zip) |
{{PACKAGES}}

Отдельный объект — ссылка в таблице ниже. Архив распакуйте и подключите папку в *Диспетчере библиотек* Archicad.
Single object — link in the table below. Unzip the archive and add the folder in Archicad *Library Manager*.

## Объекты · Objects

{{TABLE}}

**beta** — в Archicad проверено не полностью / not fully tested in Archicad.

## Зависимости · Dependencies

- Объекты КМ используют макрос `kb_mep_filter` — он есть в комплекте (`КМ/_ПМВ`). / KM objects use the included `kb_mep_filter` macro.
- Фасонка, Профиль универсальный и Маркировка сборки вызывают макросы библиотеки [kuvbur/gdl_bibl](https://github.com/kuvbur/gdl_bibl) — подключите её отдельно. / These objects call macros from [kuvbur/gdl_bibl](https://github.com/kuvbur/gdl_bibl); install it separately.
- Врезки MEP (папки `MEP`) и Насос консольный вызывают макросы библиотеки MEP kuvbur (`mep24`, [kuvbur.org](https://kuvbur.org)); в комплект они не входят, без них объекты не работают. / MEP in-line fittings (`MEP` folders) and the end-suction pump call macros from the kuvbur MEP library (`mep24`); it is not included and the objects do not work without it.

## Отказ от ответственности · Disclaimer

**RU.** Объекты предоставляются «как есть», без каких-либо гарантий. Они помогают моделировать и оформлять чертежи, но не заменяют расчёт и проверку по действующим нормам. Ответственность за проектные решения несёт проектировщик.

**EN.** The objects are provided "as is", without warranty of any kind. They help with modelling and drawings but do not replace design calculations and code checks. The designer is responsible for all design decisions.

## Лицензия · License

[CC BY 4.0](LICENSE) — можно использовать, в том числе в коммерческих проектах, изменять и распространять с указанием автора: **ml4nk.asia**.
Free to use (including commercial projects), modify and share with attribution: **ml4nk.asia**.
