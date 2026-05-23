import Foundation

/// Официальные данные по вузам Казахстана (каталог + детальные карточки).
enum KazakhstanUniversitiesCatalog {
    static let entries: [KazakhstanUniversityEntry] = [
        nu, sdu, kbtu, muit, kimep, coventry, cardiff, aitu, woosong,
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

    // MARK: - Nazarbayev University

    private static let nu = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "nu",
            name: "Nazarbayev University",
            location: "Астана, пр. Кабанбай батыра, 53",
            countryGroup: .kazakhstan,
            rank: 1,
            admissionPercent: 78,
            popularityPercent: 92,
            heroImage: "nu-edu.png",
            logoImage: "nazarbayev-university.jpg",
            about: "Ведущий исследовательский университет Казахстана. Обучение на английском языке, международные стандарты и сильные программы в инженерии, медицине, науке и гуманитарных направлениях."
        ),
        extras: UniversityDetailExtras(
            programs: [
                "Подготовительная программа и бакалавриат",
                "Подготовительная программа",
                "Бакалавриат",
            ],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(
                    title: "Кампус",
                    subtitle: "BS1–4 лаборатории, 3 спортцентра, 7 столовых, библиотека, технопарки",
                    imageName: "nazarbayev-university.jpg"
                ),
                UniversityStudentLifeCard(
                    title: "Общежитие",
                    subtitle: "120 000 – 150 000 ₸/мес · Wi‑Fi · прачечные · кухни",
                    imageName: nil
                ),
            ],
            faculties: [
                UniversityFacultyItem(name: "Школа горного дела и геонаук", icon: "mountain.2.fill", accent: .blue),
                UniversityFacultyItem(name: "Школа инженерии и цифровых наук", icon: "cpu.fill", accent: .green),
                UniversityFacultyItem(name: "Школа медицины", icon: "cross.case.fill", accent: .pink),
                UniversityFacultyItem(name: "Школа естественных и гуманитарных наук", icon: "atom", accent: .orange),
                UniversityFacultyItem(name: "Центр подготовительных программ", icon: "graduationcap.fill", accent: .purple),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "NUET",
                    value: "от 130+",
                    footnote: "Внутренний вступительный экзамен вместо ЕНТ для программ бакалавриата.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "от 6.5+",
                    footnote: "IELTS должен быть Academic version, не General.",
                    topRank: 1
                ),
                UniversityAdditionalItem(
                    title: "SAT",
                    value: "от 1.350+",
                    footnote: "SAT принимается вместо NUET для бакалавриата; конкурентные программы — 1350–1500+.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Ежемесячная стипендия для студентов бакалавриата на гранте.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "от 120.000",
                    footnote: "Современные кампусные общежития: Wi‑Fi, прачечные, кухни и зоны отдыха.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "BS1–4 лаборатории, 3 спортивных центра, таунхаусы, 7 столовых, 5 кофейнь, библиотека, технопарки, клубные дома, 2 медицинских центра, 3 магазина, 14 парковок."
        )
    )

    // MARK: - SDU

    private static let sdu = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "sdu",
            name: "SDU University",
            location: "г. Каскелен, ул. Абылай хана, 1/1",
            countryGroup: .kazakhstan,
            rank: 9,
            admissionPercent: 72,
            popularityPercent: 85,
            heroImage: "sdu.jpeg",
            logoImage: "sdu-edu-logo.jpg",
            about: "Один из ведущих частных университетов Казахстана в сфере IT, инженерии и бизнеса. Кампус в Каскелене с активной студенческой жизнью и развитой инфраструктурой."
        ),
        extras: UniversityDetailExtras(
            programs: ["Подготовительная программа", "Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Современные корпуса в Каскелене", imageName: "sdu.jpeg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "4 блока · до 1120 студентов", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Школа компьютерных наук и информационных технологий", icon: "desktopcomputer", topRank: 9, accent: .blue),
                UniversityFacultyItem(name: "Бизнес-школа", icon: "chart.bar.fill", accent: .green),
                UniversityFacultyItem(name: "Факультет педагогики и гуманитарных наук", icon: "person.3.fill", accent: .orange),
                UniversityFacultyItem(name: "Факультет права и социальных наук", icon: "scale.3d", accent: .purple),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "Сокращённый ЕНТ",
                    value: "от 45+",
                    footnote: "Поступление через сокращённый формат Национального ЕНТ.",
                    topRank: 9
                ),
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "от 120+",
                    footnote: "Типичные баллы 80–100+ в зависимости от программы.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "от 6.0+",
                    footnote: "IELTS должен быть Academic version, не General.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Ежемесячная стипендия для студентов бакалавриата на гранте.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "от 70.000",
                    footnote: "Современное кампусное жильё: Wi‑Fi, прачечные, кухни и общие зоны.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Социальная жизнь и спорт, психологическая поддержка, медицинские услуги. Более 28 студенческих клубов."
        )
    )

    // MARK: - KBTU

    private static let kbtu = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "kbtu",
            name: "КБТУ",
            location: "г. Алматы, ул. Толе би, 59",
            countryGroup: .kazakhstan,
            rank: 8,
            admissionPercent: 85,
            popularityPercent: 80,
            heroImage: "kbtu.webp.jpeg",
            logoImage: "kbtu-logo.png",
            about: "Казахстанско-Британский технический университет — программы в энергетике, нефтегазе, геологии, экономике, IT и морской индустрии."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)", "MBA и профессиональные программы"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "5 корпусов · учебные зоны · библиотека", imageName: "kbtu.webp.jpeg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "40 000 – 60 000 ₸/мес", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Школа геологии и геологоразведки", icon: "globe.americas.fill", accent: .blue),
                UniversityFacultyItem(name: "Школа энергетики и нефтегазовой индустрии", icon: "fuelpump.fill", accent: .green),
                UniversityFacultyItem(name: "Школа прикладной математики", icon: "function", accent: .red),
                UniversityFacultyItem(name: "Школа экономики и бизнеса", icon: "briefcase.fill", accent: .orange),
                UniversityFacultyItem(name: "Международная школа экономики", icon: "building.columns.fill", topRank: 8, accent: .purple),
                UniversityFacultyItem(name: "Морская академия", icon: "sailboat.fill", accent: .blue),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "от 110+",
                    footnote: "Минимальный балл зависит от программы; конкурентные направления — выше.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Ежемесячная стипендия для студентов бакалавриата на гранте.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "от 40.000",
                    footnote: "1–4 местные комнаты, Wi‑Fi, кухни, прачечная; в среднем 40 000 – 60 000 ₸/мес.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Супермаркеты и аптеки рядом, столовые и буфеты, Service Desk. Более 30 организаций: искусство, культура, наука, спорт и социальные инициативы."
        )
    )

    // MARK: - МУИТ (IITU)

    private static let muit = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "iitu",
            name: "МУИТ",
            location: "г. Алматы, ул. Манаса, 34/1",
            countryGroup: .kazakhstan,
            rank: 11,
            admissionPercent: 65,
            popularityPercent: 77,
            heroImage: "iitu-bg.jpg",
            logoImage: "iitu-logo.png",
            about: "Международный университет информационных технологий — IT, кибербезопасность, науки о данных, бизнес и медиа с упором на практику и индустрию."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "IT-кампус в Бостандыкском районе", imageName: "iitu-bg.jpg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "35 000 – 65 000 ₸/мес", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Факультет компьютерных технологий и кибербезопасности", icon: "lock.shield.fill", topRank: nil),
                UniversityFacultyItem(name: "Факультет бизнеса, медиа и менеджмента", icon: "chart.line.uptrend.xyaxis", topRank: nil),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "Сокращённый ЕНТ",
                    value: "от 25+",
                    footnote: "Поступление через сокращённый формат Национального ЕНТ.",
                    topRank: 11
                ),
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "от 90+",
                    footnote: "Типичные баллы 80–100+ в зависимости от программы.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Ежемесячная стипендия для студентов бакалавриата на гранте.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "от 35.000",
                    footnote: "Партнёрские хостелы Nice-1 и Nice-2; Wi‑Fi, прачечные, общие зоны.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Клубы по спорту, IT, бизнесу и творчеству; волонтёрство; хакатоны; культурные фестивали; карьерные ярмарки и стажировки."
        )
    )

    // MARK: - KIMEP

    private static let kimep = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "kimep",
            name: "KIMEP University",
            location: "г. Алматы, ул. Абая, 2",
            countryGroup: .kazakhstan,
            rank: 15,
            admissionPercent: 74,
            popularityPercent: 82,
            heroImage: "kimep-bg.png",
            logoImage: "kimep-logo.png",
            about: "KIMEP University — международный университет в Алматы с программами на английском языке в бизнесе, экономике, социальных науках и гуманитарных направлениях."
        ),
        extras: UniversityDetailExtras(
            programs: ["Foundation", "Бакалавриат", "Магистратура", "MBA"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Центральный кампус в Алматы", imageName: "kimep-bg.png"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "Уточняйте в приёмной комиссии", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Бизнес-школа", icon: "briefcase.fill", accent: .blue),
                UniversityFacultyItem(name: "Экономика и финансы", icon: "banknote.fill", accent: .green),
                UniversityFacultyItem(name: "Социальные науки", icon: "person.3.fill", accent: .orange),
                UniversityFacultyItem(name: "Гуманитарные науки", icon: "book.fill", accent: .purple),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "от 6.0+",
                    footnote: "IELTS Academic для программ на английском языке.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Гранты и стипендии для сильных абитуриентов.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Студенческие клубы, дебаты, карьерные ярмарки, международные обмены и стажировки."
        )
    )

    // MARK: - Coventry Kazakhstan

    private static let coventry = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "coventry",
            name: "Coventry University",
            location: "Астана, Кургальжинское шоссе, 13А",
            countryGroup: .kazakhstan,
            rank: 558,
            admissionPercent: 71,
            popularityPercent: 92,
            heroImage: "coventry.jpeg",
            logoImage: "coventry-university-logo-png_seeklogo-479465.png",
            about: "Филиал Coventry University в Казахстане — британские программы на английском языке в бизнесе, IT, инженерии и аналитике данных."
        ),
        extras: UniversityDetailExtras(
            programs: ["Подготовительная программа", "Бакалавриат"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Современный кампус в Астане", imageName: "coventry.jpeg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "В процессе · уточняйте в приёмной комиссии", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Компьютерные науки (IT, программирование)", icon: "desktopcomputer", accent: .green),
                UniversityFacultyItem(name: "Бизнес и менеджмент", icon: "briefcase.fill", accent: .blue),
                UniversityFacultyItem(name: "Инженерия", icon: "gearshape.2.fill", accent: .orange),
                UniversityFacultyItem(name: "Data Science и аналитика данных", icon: "chart.xyaxis.line", topRank: 558, accent: .purple),
                UniversityFacultyItem(name: "Экономика и финансы", icon: "banknote.fill", accent: .red),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "Принимается",
                    footnote: "Результаты ЕНТ учитываются при поступлении.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "от 5.5+",
                    footnote: "IELTS Academic; для бакалавриата обычно не ниже 6.0.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Ежемесячная стипендия для студентов бакалавриата на гранте.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Спортивные секции, клубы (танцы, музыка, IT, дебаты), киноклубы, фестивали, пикники, воркшопы и хакатоны."
        )
    )

    // MARK: - Cardiff Kazakhstan

    private static let cardiff = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "cardiff",
            name: "Cardiff University",
            location: "Астана, Кургальжинское шоссе, 13А",
            countryGroup: .kazakhstan,
            rank: 180,
            admissionPercent: 78,
            popularityPercent: 80,
            heroImage: "cardiff-bg.jpg",
            logoImage: "cardiff-logo.jpg",
            about: "Cardiff University Kazakhstan — международные программы в бизнесе, IT, экономике и международных отношениях."
        ),
        extras: UniversityDetailExtras(
            programs: [
                "Подготовительная программа",
                "Бизнес-менеджмент",
                "Гражданское строительство",
                "Компьютерные науки",
                "Искусственный интеллект и data science",
                "Экономика и бизнес",
            ],
            studentLifeTitle: "Общежитие и кампус",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Городской кампус в Астане", imageName: "cardiff-bg.jpg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "Собственного общежития пока нет", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Бизнес и менеджмент", icon: "briefcase.fill", accent: .blue),
                UniversityFacultyItem(name: "Компьютерные науки (IT)", icon: "desktopcomputer", accent: .green),
                UniversityFacultyItem(name: "Экономика и финансы", icon: "banknote.fill", accent: .red),
                UniversityFacultyItem(name: "Международные отношения", icon: "globe.europe.africa.fill", accent: .orange),
                UniversityFacultyItem(name: "MBA (бизнес-администрирование)", icon: "chart.bar.fill", accent: .purple),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "от 5.5+",
                    footnote: "IELTS Academic; для бакалавриата обычно не ниже 6.0.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "от 41.000",
                    footnote: "Ежемесячная стипендия для студентов бакалавриата на гранте.",
                    topRank: 180
                ),
            ],
            dormitoryDetail: nil,
            activities: "Студенческие клубы, спорт, культурные мероприятия, лекции и воркшопы, научные проекты, карьерные сервисы и стажировки."
        )
    )

    // MARK: - AITU

    private static let aitu = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "aitu",
            name: "Astana IT University",
            location: "Астана, пр. Мангилик Ел, 55/11 (EXPO, C1)",
            countryGroup: .kazakhstan,
            rank: 10,
            admissionPercent: 88,
            popularityPercent: 90,
            heroImage: "aitu.jpg",
            logoImage: "astana-it-university-logo.jpg",
            about: "Astana IT University — программная инженерия, ИИ, кибербезопасность, цифровое госуправление и креативные индустрии."
        ),
        extras: UniversityDetailExtras(
            programs: ["Foundation", "Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "EXPO Business Center, блок C1", imageName: "aitu.jpg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "2–4 местные комнаты", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Школа программной инженерии", icon: "chevron.left.forwardslash.chevron.right", topRank: nil),
                UniversityFacultyItem(name: "Школа ИИ и науки о данных", icon: "brain.head.profile", topRank: nil),
                UniversityFacultyItem(name: "Школа кибербезопасности", icon: "lock.shield.fill", topRank: nil),
                UniversityFacultyItem(name: "Школа интеллектуальных систем", icon: "cpu", topRank: nil),
                UniversityFacultyItem(name: "Школа креативных индустрий", icon: "paintpalette.fill", topRank: nil),
                UniversityFacultyItem(name: "Школа цифрового госуправления", icon: "building.2.fill", topRank: nil),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "Принимается",
                    footnote: "Результаты ЕНТ учитываются при поступлении.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "КТА",
                    value: "Принимается",
                    footnote: "Креативный тест доступен для отдельных программ.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "По заявке",
                    footnote: "Заявки через My DU (август). 2–4 местные комнаты; общие кухни и столовые.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Более 30 студенческих клубов: проекты, лидерство, интеллектуальные и творческие инициативы."
        )
    )

    // MARK: - Woosong Turkistan

    private static let woosong = KazakhstanUniversityEntry(
        catalog: UniversityCatalogItem(
            id: "woosong",
            name: "Woosong University",
            location: "г. Туркестан, здание 39/160",
            countryGroup: .kazakhstan,
            rank: 18,
            admissionPercent: 70,
            popularityPercent: 75,
            heroImage: "woosong-bg.jpg",
            logoImage: "woosong-logo.jpg",
            about: "Woosong University Kazakhstan — бизнес, IT, гостиничный бизнес, кулинария, медиа и программы двойного диплома."
        ),
        extras: UniversityDetailExtras(
            programs: ["Бакалавриат", "Программы двойного диплома", "Подготовительные / языковые программы"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: [
                UniversityStudentLifeCard(title: "Кампус", subtitle: "Кампус в Туркестане", imageName: "woosong-bg.jpg"),
                UniversityStudentLifeCard(title: "Общежитие", subtitle: "$100–250/мес", imageName: nil),
            ],
            faculties: [
                UniversityFacultyItem(name: "Бизнес и менеджмент (SolBridge)", icon: "briefcase.fill", topRank: nil),
                UniversityFacultyItem(name: "ИИ и Data Science", icon: "brain.head.profile", topRank: nil),
                UniversityFacultyItem(name: "Компьютерные науки / IT", icon: "desktopcomputer", topRank: nil),
                UniversityFacultyItem(name: "Гостиничный и ресторанный бизнес", icon: "fork.knife", topRank: nil),
                UniversityFacultyItem(name: "Медиа и коммуникации", icon: "megaphone.fill", topRank: nil),
            ],
            additional: [
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "Принимается",
                    footnote: "Результаты ЕНТ учитываются при поступлении.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "$100–250",
                    footnote: "В месяц, 2–4 местные комнаты; питание оплачивается отдельно.",
                    topRank: nil
                ),
            ],
            dormitoryDetail: nil,
            activities: "Более 13 студенческих клубов (технологии, спорт, фото, музыка). Каждый семестр — Club Expo."
        )
    )
}

struct KazakhstanUniversityEntry {
    let catalog: UniversityCatalogItem
    let extras: UniversityDetailExtras
}
