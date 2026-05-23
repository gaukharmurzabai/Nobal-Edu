import Foundation

/// Зарубежные вузы — каталог и детальные карточки.
enum AbroadUniversitiesCatalog {
    static let entries: [AbroadUniversityEntry] = [
        cuhkShenzhen, mbzuai, hkbu, cityu, seoultech,
    ]

    static var catalogItems: [UniversityCatalogItem] {
        entries.map(\.catalog)
    }

    static func extras(for university: UniversityCatalogItem) -> UniversityDetailExtras? {
        if let hit = entries.first(where: { $0.catalog.id == university.id || UniversityNavigatorData.namesMatch($0.catalog.name, university.name) }) {
            return hit.extras
        }
        return nil
    }

    private static func examRequirements(ielts: String, sat: String?) -> [UniversityAdditionalItem] {
        var items: [UniversityAdditionalItem] = [
            UniversityAdditionalItem(
                title: "IELTS",
                value: ielts,
                footnote: "Academic version, если не указано иное.",
                topRank: nil
            ),
        ]
        if let sat {
            items.append(
                UniversityAdditionalItem(
                    title: "SAT",
                    value: sat,
                    footnote: "Конкурентные программы могут требовать выше.",
                    topRank: nil
                )
            )
        } else {
            items.append(
                UniversityAdditionalItem(
                    title: "SAT",
                    value: "Не требуется",
                    footnote: "Для большинства программ.",
                    topRank: nil
                )
            )
        }
        items.append(
            UniversityAdditionalItem(
                title: "ЕНТ",
                value: "Не требуется",
                footnote: "Международное поступление.",
                topRank: nil
            )
        )
        return items
    }

    // MARK: - CUHK Shenzhen

    private static let cuhkShenzhen = AbroadUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "cuhk",
            name: "CUHK (Shenzhen)",
            location: "Шэньчжэнь, Китай · Longxiang Blvd 2001",
            countryGroup: .international,
            rank: 1200,
            admissionPercent: 47,
            popularityPercent: 88,
            heroImage: "CUHK_SZ_pic_cover.jpg",
            logoImage: "cuhk-logo.png",
            about: "Китайский университет Гонконга (Шэньчжэнь) — международный кампус с программами в бизнесе, науках о данных, инженерии, науке и медицине на английском языке."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(
                    title: "Кампус",
                    subtitle: "Удобный кампус с новыми учебными корпусами",
                    imageName: "CUHK_SZ_pic_cover.jpg"
                ),
                UniversityStudentLifeCard(
                    title: "Общежитие",
                    subtitle: "Первокурсники живут в комнатах на 3–4 человека",
                    imageName: nil
                ),
            ],
            faculties: [
                UniversityFacultyItem(name: "Школа инженерии", icon: "gearshape.2.fill", accent: .blue),
                UniversityFacultyItem(name: "Бизнес", icon: "briefcase.fill", accent: .green),
                UniversityFacultyItem(name: "Медицина", icon: "cross.case.fill", accent: .pink),
                UniversityFacultyItem(name: "Науки", icon: "atom", accent: .red),
                UniversityFacultyItem(name: "Образование", icon: "book.fill", accent: .orange),
                UniversityFacultyItem(name: "Социальные науки", icon: "person.3.fill", accent: .purple),
                UniversityFacultyItem(name: "Искусство", icon: "paintpalette.fill", accent: .pink),
                UniversityFacultyItem(name: "Право", icon: "scale.3d", accent: .blue),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "от 6.0+",
                    footnote: "IELTS должен быть Academic version, не General.",
                    topRank: 1200
                ),
                UniversityAdditionalItem(
                    title: "SAT",
                    value: "от 1.350+",
                    footnote: "Более высокий балл повышает шансы на поступление.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 60.000",
                    footnote: "Entry scholarship и другие способы получить финансирование.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "от 20.000",
                    footnote: "Современное кампусное жильё: комнаты на 2–4 человека, коммунальные услуги отдельно.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "50+ клубов (спорт, бизнес, IT, art). College system: мероприятия внутри колледжей, cultural nights, hackathons, research groups и стартап-активности."
        )
    )

    // MARK: - MBZUAI

    private static let mbzuai = AbroadUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "mbzuai",
            name: "MBZUAI",
            location: "Абу-Даби, ОАЭ · Masdar City",
            countryGroup: .international,
            rank: 1,
            admissionPercent: 61,
            popularityPercent: 87,
            heroImage: "MBZUAI-B1-building-1295px-e1657217162929.png",
            logoImage: "MBZUAI-logo.jpg",
            about: "Университет искусственного интеллекта имени Мохаммеда бен Заида — ведущий вуз в области ИИ: машинное обучение, компьютерное зрение, обработка языка и робототехника."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Кампус Masdar City",
            studentLifeCards: [
                UniversityStudentLifeCard(
                    title: "Кампус",
                    subtitle: "Современный AI-кампус",
                    imageName: "MBZUAI-B1-building-1295px-e1657217162929.png"
                ),
                UniversityStudentLifeCard(
                    title: "Общежитие",
                    subtitle: "1–2 места · часто по стипендии",
                    imageName: nil
                ),
            ],
            faculties: [
                UniversityFacultyItem(name: "Машинное обучение", icon: "brain.head.profile", accent: .blue),
                UniversityFacultyItem(name: "Компьютерное зрение", icon: "eye.fill", accent: .green),
                UniversityFacultyItem(name: "NLP", icon: "text.word.spacing", accent: .orange),
                UniversityFacultyItem(name: "Робототехника", icon: "gearshape.2.fill", accent: .purple),
                UniversityFacultyItem(name: "ИИ и науки о данных", icon: "cpu.fill", topRank: 1, accent: .blue),
            ],
            additional: [
                UniversityAdditionalItem(title: "IELTS", value: "от 6.5+", footnote: "Часто выше для конкурентных программ.", topRank: nil),
                UniversityAdditionalItem(title: "SAT", value: "Не требуется", footnote: "Фокус на академическом портфолио и IELTS.", topRank: nil),
                UniversityAdditionalItem(title: "Общежитие", value: "По стипендии", footnote: "Часто бесплатно или покрывается полной стипендией.", topRank: nil),
            ],
            dormitoryDetail: nil,
            activities: "Хакатоны, научные семинары, исследовательские проекты, робототехнические соревнования и стажировки в AI-компаниях."
        )
    )

    // MARK: - HKBU

    private static let hkbu = AbroadUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "hkbu",
            name: "HKBU",
            location: "Гонконг · 34 Renfrew Road, Kowloon Tong",
            countryGroup: .international,
            rank: 1100,
            admissionPercent: 76,
            popularityPercent: 71,
            heroImage: "hkbu-bg.png",
            logoImage: "hkbu-logo.png",
            about: "Hong Kong Baptist University — сильные программы в коммуникациях, искусстве, бизнесе, науке и китайской медицине."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)", "MBA и профессиональные программы"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Kowloon Tong", imageName: "hkbu-bg.png"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "12 000–22 000 HKD/год", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Факультет искусств", icon: "paintpalette.fill", accent: .pink),
                UniversityFacultyItem(name: "Школа бизнеса", icon: "briefcase.fill", accent: .green),
                UniversityFacultyItem(name: "Факультет наук", icon: "atom", accent: .blue),
                UniversityFacultyItem(name: "Факультет социальных наук", icon: "person.3.fill", accent: .orange),
                UniversityFacultyItem(name: "Школа коммуникаций", icon: "megaphone.fill", accent: .purple),
                UniversityFacultyItem(name: "Академия визуальных искусств", icon: "camera.fill", accent: .red),
                UniversityFacultyItem(name: "Школа китайской медицины", icon: "leaf.fill", accent: .green),
            ],
            additional: examRequirements(ielts: "от 6.0+", sat: "~1200–1350+") + [
                UniversityAdditionalItem(
                    title: "Общежитие",
                    value: "12–22 тыс. HKD",
                    footnote: "2–4 местные комнаты; мест ограничено.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Более 100 клубов (спорт, медиа, бизнес, искусство), дебаты, предпринимательские и культурные мероприятия, спортивные команды, медиа-проекты (радио, ТВ, кино)."
        )
    )

    // MARK: - CityU

    private static let cityu = AbroadUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "cityu",
            name: "CityU",
            location: "Гонконг · Tat Chee Avenue, Kowloon Tong",
            countryGroup: .international,
            rank: 1113,
            admissionPercent: 88,
            popularityPercent: 61,
            heroImage: "cityU-bg.jpg",
            logoImage: "cityU-logo.jpg",
            about: "City University of Hong Kong — инженерия, бизнес, IT, креативные медиа и право. Программа двойного диплома с Satbayev University (Сатпаев)."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Двойной диплом · Satbayev University", imageName: "cityU-bg.jpg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "15 000–30 000 HKD/год", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Бизнес", icon: "briefcase.fill", accent: .green),
                UniversityFacultyItem(name: "Наука и инженерия", icon: "gearshape.2.fill", accent: .blue),
                UniversityFacultyItem(name: "Компьютерные науки / Data Science", icon: "desktopcomputer", accent: .purple),
                UniversityFacultyItem(name: "Креативные медиа", icon: "film.fill", accent: .orange),
                UniversityFacultyItem(name: "Энергетика и экология", icon: "leaf.fill", accent: .green),
                UniversityFacultyItem(name: "Право", icon: "scale.3d", accent: .red),
                UniversityFacultyItem(name: "Социальные науки", icon: "person.3.fill", accent: .blue),
            ],
            additional: examRequirements(ielts: "от 6.5+", sat: "~1300–1450+") + [
                UniversityAdditionalItem(
                    title: "Общежитие",
                    value: "15–30 тыс. HKD",
                    footnote: "2–3 человека в комнате, рядом с кампусом.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "100+ клубов: спорт, бизнес, IT, стартап и инновационные проекты, обменные программы (exchange)."
        )
    )

    // MARK: - SeoulTech

    private static let seoultech = AbroadUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "seoultech",
            name: "SeoulTech",
            location: "Сеул, Корея · 232 Gongneung-ro, Nowon-gu",
            countryGroup: .international,
            rank: 850,
            admissionPercent: 70,
            popularityPercent: 78,
            heroImage: "seoultech-bg.jpg",
            logoImage: "seoultech-logo.jpg",
            about: "Seoul National University of Science and Technology — инженерия, IT, дизайн и наука. Программа двойного диплома с университетом имени Коркыт Ата (Туркестан)."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Двойной диплом · Университет имени Коркыт Ата", imageName: "seoultech-bg.jpg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "$500–1 500/семестр", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Инженерия", icon: "gearshape.2.fill", accent: .blue),
                UniversityFacultyItem(name: "IT и компьютерные науки", icon: "desktopcomputer", accent: .green),
                UniversityFacultyItem(name: "Бизнес и технологии", icon: "chart.bar.fill", accent: .orange),
                UniversityFacultyItem(name: "Дизайн и искусство", icon: "paintpalette.fill", accent: .pink),
                UniversityFacultyItem(name: "Науки", icon: "atom", accent: .red),
                UniversityFacultyItem(name: "Энергетика и экология", icon: "leaf.fill", accent: .green),
            ],
            additional: examRequirements(ielts: "от 5.5–6.0+", sat: nil) + [
                UniversityAdditionalItem(
                    title: "Общежитие",
                    value: "$500–1 500",
                    footnote: "За семестр, 1–2 человека в комнате на кампусе.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Студенческие клубы (спорт, IT, культура), инженерные и research-проекты, обменные программы, фестивали и кампус-ивенты."
        )
    )
}

struct AbroadUniversityEntry {
    let catalog: UniversityCatalogItem
    let extras: UniversityDetailExtras
}
