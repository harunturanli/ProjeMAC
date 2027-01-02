/// Every text the app shows, in the four languages. The Turkish line is the text as it stands in the code; `{}` marks
/// a value there. Translations name the values `{0}`, `{1}`… and choose singular or plural with `{0:task|tasks}`.
/// `\n` and `\t` are written out, and a space at the beginning belongs to the text.
enum Translations {
    static let source = #"""
# Project template and sample project

tr: Yeni Proje
en: New Project
de: Neues Projekt
fr: Nouveau projet

tr: Standart (TR)
en: Standard
de: Standard
fr: Standard

tr: Standart
en: Standard
de: Standard
fr: Standard

tr: ProjeMAC yerel proje dosyası (.mproj)
en: ProjeMAC local project file (.mproj)
de: Lokale ProjeMAC-Projektdatei (.mproj)
fr: Fichier de projet local ProjeMAC (.mproj)

tr: ERP Geçişi ve Ofis Taşınması
en: ERP Rollout and Office Move
de: ERP-Einführung und Büroumzug
fr: Déploiement ERP et déménagement

tr: Proje Yönetimi
en: Project Management
de: Projektmanagement
fr: Gestion de projet

tr: Proje başlatma ve sözleşme
en: Project initiation and contract
de: Projektinitiierung und Vertrag
fr: Lancement du projet et contrat

tr: Paydaş analizi
en: Stakeholder analysis
de: Stakeholder-Analyse
fr: Analyse des parties prenantes

tr: Proje planının onayı
en: Project plan approval
de: Freigabe des Projektplans
fr: Validation du plan de projet

tr: Başlangıç onayı
en: Kick-off approved
de: Startfreigabe
fr: Démarrage validé

tr: Analiz
en: Analysis
de: Analyse
fr: Analyse

tr: Süreç analizi
en: Process analysis
de: Prozessanalyse
fr: Analyse des processus

tr: Finans süreçleri
en: Finance processes
de: Finanzprozesse
fr: Processus financiers

tr: Satınalma süreçleri
en: Purchasing processes
de: Einkaufsprozesse
fr: Processus d'achat

tr: Üretim ve lojistik süreçleri
en: Production and logistics processes
de: Produktions- und Logistikprozesse
fr: Processus de production et de logistique

tr: Veri envanteri
en: Data inventory
de: Dateninventar
fr: Inventaire des données

tr: Analiz dokümanı
en: Analysis document
de: Analysedokument
fr: Document d'analyse

tr: Analiz onayı
en: Analysis approved
de: Analyse freigegeben
fr: Analyse validée

tr: Tasarım
en: Design
de: Entwurf
fr: Conception

tr: Sistem mimarisi
en: System architecture
de: Systemarchitektur
fr: Architecture du système

tr: Arayüz tasarımı
en: User interface design
de: Oberflächendesign
fr: Conception de l'interface

tr: Entegrasyon tasarımı
en: Integration design
de: Integrationsentwurf
fr: Conception des intégrations

tr: Güvenlik tasarımı
en: Security design
de: Sicherheitskonzept
fr: Conception de la sécurité

tr: Tasarım onayı
en: Design approved
de: Entwurf freigegeben
fr: Conception validée

tr: Geliştirme
en: Development
de: Entwicklung
fr: Développement

tr: Backend geliştirme
en: Backend development
de: Backend-Entwicklung
fr: Développement backend

tr: Servisler: stok, cari, fatura.\nRisk: API sözleşmesinin gecikmesi.
en: Services: inventory, accounts, invoicing.\nRisk: late delivery of the API contract.
de: Dienste: Lager, Konten, Rechnungen.\nRisiko: verspätete API-Vereinbarung.
fr: Services : stock, comptes, facturation.\nRisque : retard du contrat d'API.

tr: Frontend geliştirme
en: Frontend development
de: Frontend-Entwicklung
fr: Développement frontend

tr: Entegrasyonlar
en: Integrations
de: Integrationen
fr: Intégrations

tr: Rapor modülü
en: Reporting module
de: Berichtsmodul
fr: Module de rapports

tr: Veri göçü araçları
en: Data migration tools
de: Werkzeuge für die Datenmigration
fr: Outils de migration des données

tr: Kod tamamlandı
en: Code complete
de: Code fertiggestellt
fr: Code terminé

tr: Test
en: Testing
de: Test
fr: Tests

tr: Test ortamı kurulumu
en: Test environment setup
de: Aufbau der Testumgebung
fr: Mise en place de l'environnement de test

tr: Entegrasyon testi
en: Integration test
de: Integrationstest
fr: Test d'intégration

tr: Performans testi
en: Performance test
de: Leistungstest
fr: Test de performance

tr: Kullanıcı kabul testi
en: User acceptance test
de: Benutzerakzeptanztest
fr: Recette utilisateur

tr: Test onayı
en: Testing approved
de: Test freigegeben
fr: Tests validés

tr: Taşınma ve Altyapı
en: Move and Infrastructure
de: Umzug und Infrastruktur
fr: Déménagement et infrastructure

tr: Sunucu alımı
en: Server purchase
de: Serverbeschaffung
fr: Achat des serveurs

tr: Kablolama
en: Cabling
de: Verkabelung
fr: Câblage

tr: Ofis taşıma
en: Office move
de: Büroumzug
fr: Déménagement des bureaux

tr: Eğitim salonu hazırlığı
en: Training room preparation
de: Vorbereitung des Schulungsraums
fr: Préparation de la salle de formation

tr: Lisans yenileme
en: License renewal
de: Lizenzverlängerung
fr: Renouvellement des licences

tr: Yayına Alma
en: Go-Live
de: Inbetriebnahme
fr: Mise en production

tr: Kullanıcı eğitimi
en: User training
de: Anwenderschulung
fr: Formation des utilisateurs

tr: Geçiş provası
en: Cutover rehearsal
de: Probeumstellung
fr: Répétition de la bascule

tr: Canlıya geçiş
en: Cutover
de: Umstellung
fr: Bascule

tr: Yönetim kurulu sunumu
en: Board presentation
de: Vorstandspräsentation
fr: Présentation au conseil d'administration

tr: Canlı kullanım
en: Live operation
de: Produktivbetrieb
fr: Exploitation en production

tr: Hypercare desteği
en: Hypercare support
de: Hypercare-Betreuung
fr: Support hypercare

tr: Proje kapanışı
en: Project closure
de: Projektabschluss
fr: Clôture du projet

tr: Proje Yöneticisi
en: Project Manager
de: Projektleitung
fr: Chef de projet

tr: PY
en: PM
de: PL
fr: CP

tr: İş Analisti Ekibi
en: Business Analysts
de: Business-Analysten
fr: Analystes métier

tr: İA
en: BA
de: BA
fr: AM

tr: Yazılım Ekibi
en: Software Team
de: Softwareteam
fr: Équipe logicielle

tr: YE
en: ST
de: SW
fr: EL

tr: Test Uzmanı
en: Test Specialist
de: Testspezialist
fr: Spécialiste des tests

tr: TU
en: TS
de: TS
fr: ST

tr: Cat6 kablo (m)
en: Cat6 cable (m)
de: Cat6-Kabel (m)
fr: Câble Cat6 (m)

tr: CK
en: CC
de: CK
fr: CC

tr: Nakliye firması
en: Moving company
de: Umzugsunternehmen
fr: Entreprise de déménagement

tr: NF
en: MC
de: UU
fr: ED


# Turkish public holidays

tr: Yılbaşı
en: New Year's Day
de: Neujahr
fr: Jour de l'An

tr: Ulusal Egemenlik ve Çocuk Bayramı
en: National Sovereignty and Children's Day
de: Tag der Nationalen Souveränität und des Kindes
fr: Fête de la Souveraineté nationale et des Enfants

tr: Emek ve Dayanışma Günü
en: Labour and Solidarity Day
de: Tag der Arbeit und Solidarität
fr: Fête du Travail et de la Solidarité

tr: Atatürk'ü Anma, Gençlik ve Spor Bayramı
en: Commemoration of Atatürk, Youth and Sports Day
de: Gedenken an Atatürk, Tag der Jugend und des Sports
fr: Commémoration d'Atatürk, Fête de la Jeunesse et des Sports

tr: Demokrasi ve Millî Birlik Günü
en: Democracy and National Unity Day
de: Tag der Demokratie und Nationalen Einheit
fr: Journée de la Démocratie et de l'Unité nationale

tr: Zafer Bayramı
en: Victory Day
de: Tag des Sieges
fr: Fête de la Victoire

tr: Cumhuriyet Bayramı Arifesi
en: Republic Day Eve
de: Vorabend des Tags der Republik
fr: Veille de la Fête de la République

tr: Cumhuriyet Bayramı
en: Republic Day
de: Tag der Republik
fr: Fête de la République

tr: Ramazan Bayramı
en: Eid al-Fitr
de: Ramadanfest
fr: Aïd el-Fitr

tr: Kurban Bayramı
en: Eid al-Adha
de: Opferfest
fr: Aïd el-Adha


# Status, constraints and scheduling conflicts

tr: Tamamlandı
en: Completed
de: Abgeschlossen
fr: Terminé

tr: Devam ediyor
en: In progress
de: In Arbeit
fr: En cours

tr: Gecikti
en: Late
de: Verspätet
fr: En retard

tr: Başlamadı
en: Not started
de: Nicht begonnen
fr: Non commencé

tr: Sabit maliyetler
en: Fixed costs
de: Feste Kosten
fr: Coûts fixes

tr: Diğer görevler
en: Other tasks
de: Andere Vorgänge
fr: Autres tâches

tr: Olabildiğince erken
en: As soon as possible
de: So früh wie möglich
fr: Dès que possible

tr: Olabildiğince geç
en: As late as possible
de: So spät wie möglich
fr: Le plus tard possible

tr: Kesin başlangıç
en: Must start on
de: Muss anfangen am
fr: Doit commencer le

tr: Kesin bitiş
en: Must finish on
de: Muss enden am
fr: Doit finir le

tr: En erken başlangıç
en: Start no earlier than
de: Anfang nicht früher als
fr: Début au plus tôt le

tr: En geç başlangıç
en: Start no later than
de: Anfang nicht später als
fr: Début au plus tard le

tr: En erken bitiş
en: Finish no earlier than
de: Ende nicht früher als
fr: Fin au plus tôt le

tr: En geç bitiş
en: Finish no later than
de: Ende nicht später als
fr: Fin au plus tard le

tr: '{}' elle planlandı ve öncüllerinin izin verdiğinden önce başlıyor.
en: '{0}' is scheduled manually and starts before its predecessors allow.
de: „{0}“ ist manuell geplant und beginnt früher, als die Vorgänger zulassen.
fr: « {0} » est planifiée manuellement et commence avant ce que ses prédécesseurs permettent.

tr: Otomatik planla
en: Schedule automatically
de: Automatisch planen
fr: Planifier automatiquement

tr: Özet görev bağı uygulanamıyor: {} → {} ({}).
en: The summary task link cannot be applied: {0} → {1} ({2}).
de: Die Verknüpfung mit dem Sammelvorgang ist nicht möglich: {0} → {1} ({2}).
fr: Le lien avec la tâche récapitulative ne peut pas être appliqué : {0} → {1} ({2}).

tr: Bağı kaldır
en: Remove link
de: Verknüpfung entfernen
fr: Supprimer le lien

tr: Bağı kaldır: {} → {}
en: Remove link: {0} → {1}
de: Verknüpfung entfernen: {0} → {1}
fr: Supprimer le lien : {0} → {1}

tr: Döngüsel bağımlılık tespit edildi: {} → {}
en: Circular dependency found: {0} → {1}
de: Zirkuläre Abhängigkeit gefunden: {0} → {1}
fr: Dépendance circulaire détectée : {0} → {1}

tr: '{}' görevinin Kesin başlangıç (MSO) kısıtı, öncül görevlerin zorladığı başlangıç tarihinden önce.
en: The "Must start on" (MSO) constraint of '{0}' is earlier than the start its predecessors require.
de: Die Einschränkung „Muss anfangen am“ (MSO) von „{0}“ liegt vor dem Anfang, den die Vorgänger verlangen.
fr: La contrainte « Doit commencer le » (MSO) de « {0} » est antérieure au début imposé par ses prédécesseurs.

tr: Kısıtı kaldır
en: Remove constraint
de: Einschränkung entfernen
fr: Supprimer la contrainte

tr: '{}' görevinin En geç başlangıç (SNLT) kısıtı aşıldı.
en: '{0}' misses its "Start no later than" (SNLT) constraint.
de: „{0}“ überschreitet die Einschränkung „Anfang nicht später als“ (SNLT).
fr: « {0} » dépasse sa contrainte « Début au plus tard le » (SNLT).

tr: '{}' görevinin Kesin bitiş (MFO) kısıtı, öncül görevlerin zorladığı bitiş tarihinden önce.
en: The "Must finish on" (MFO) constraint of '{0}' is earlier than the finish its predecessors require.
de: Die Einschränkung „Muss enden am“ (MFO) von „{0}“ liegt vor dem Ende, das die Vorgänger verlangen.
fr: La contrainte « Doit finir le » (MFO) de « {0} » est antérieure à la fin imposée par ses prédécesseurs.

tr: '{}' görevinin En geç bitiş (FNLT) kısıtı aşıldı.
en: '{0}' misses its "Finish no later than" (FNLT) constraint.
de: „{0}“ überschreitet die Einschränkung „Ende nicht später als“ (FNLT).
fr: « {0} » dépasse sa contrainte « Fin au plus tard le » (FNLT).


# Files: XML, .mpp, CSV, PDF and PNG

tr: PNG Görsel
en: PNG Image
de: PNG-Bild
fr: Image PNG

tr: İzin
en: Leave
de: Abwesenheit
fr: Congé

tr: Çalışma Günü
en: Working Day
de: Arbeitstag
fr: Jour ouvré

tr: Tatil
en: Holiday
de: Feiertag
fr: Jour férié

tr: Bu dosya bir MS Project XML dosyası değil.
en: This file is not an MS Project XML file.
de: Diese Datei ist keine MS-Project-XML-Datei.
fr: Ce fichier n'est pas un fichier XML MS Project.

tr: Dosya bozuk ya da XML değil.
en: The file is damaged or not XML.
de: Die Datei ist beschädigt oder kein XML.
fr: Le fichier est endommagé ou n'est pas au format XML.

tr: İçe Aktarılan Proje
en: Imported Project
de: Importiertes Projekt
fr: Projet importé

tr: Adsız görev
en: Untitled task
de: Unbenannter Vorgang
fr: Tâche sans nom

tr: Müşteri
en: Customer
de: Kunde
fr: Client

tr: WBS
en: WBS
de: PSP
fr: WBS

tr: Görev Adı
en: Task Name
de: Vorgangsname
fr: Nom de la tâche

tr: Tür
en: Type
de: Art
fr: Type

tr: Süre
en: Duration
de: Dauer
fr: Durée

tr: Başlangıç
en: Start
de: Anfang
fr: Début

tr: Bitiş
en: Finish
de: Ende
fr: Fin

tr: Öncüller
en: Predecessors
de: Vorgänger
fr: Prédécesseurs

tr: % Tamamlanma
en: % Complete
de: % Abgeschlossen
fr: % Achevé

tr: Maliyet
en: Cost
de: Kosten
fr: Coût

tr: Maliyet ({})
en: Cost ({0})
de: Kosten ({0})
fr: Coût ({0})

tr: Sabit Maliyet
en: Fixed Cost
de: Feste Kosten
fr: Coût fixe

tr: Planlama
en: Scheduling
de: Planung
fr: Planification

tr: Kısıt
en: Constraint
de: Einschränkung
fr: Contrainte

tr: Kısıt Tarihi
en: Constraint Date
de: Einschränkungstermin
fr: Date de contrainte

tr: Manuel
en: Manual
de: Manuell
fr: Manuelle

tr: Sayfa {} / {}
en: Page {0} / {1}
de: Seite {0} / {1}
fr: Page {0} / {1}

tr: {}. görev ({}): {}
en: Task {0} ({1}): {2}
de: Vorgang {0} ({1}): {2}
fr: Tâche {0} ({1}) : {2}

tr: süre anlaşılamadı, 1 gün yazıldı: {}
en: duration not understood, 1 day used: {0}
de: Dauer nicht verstanden, 1 Tag eingetragen: {0}
fr: durée non comprise, 1 jour inscrit : {0}

tr: yüzde anlaşılamadı: {}
en: percentage not understood: {0}
de: Prozentwert nicht verstanden: {0}
fr: pourcentage non compris : {0}

tr: sabit maliyet anlaşılamadı: {}
en: fixed cost not understood: {0}
de: feste Kosten nicht verstanden: {0}
fr: coût fixe non compris : {0}

tr: kısıt anlaşılamadı: {}
en: constraint not understood: {0}
de: Einschränkung nicht verstanden: {0}
fr: contrainte non comprise : {0}

tr: kısıt tarihi anlaşılamadı: {}
en: constraint date not understood: {0}
de: Einschränkungstermin nicht verstanden: {0}
fr: date de contrainte non comprise : {0}

tr: başlangıç anlaşılamadı: {}
en: start not understood: {0}
de: Anfang nicht verstanden: {0}
fr: début non compris : {0}

tr: öncül anlaşılamadı: {}
en: predecessor not understood: {0}
de: Vorgänger nicht verstanden: {0}
fr: prédécesseur non compris : {0}

tr: öncül satırı kullanılamıyor: {}
en: predecessor row cannot be used: {0}
de: Vorgängerzeile nicht verwendbar: {0}
fr: ligne de prédécesseur inutilisable : {0}

tr: MS Project XML dışa aktarıldı.
en: MS Project XML exported.
de: MS-Project-XML exportiert.
fr: XML MS Project exporté.

tr: XML yazma hatası: {}
en: XML could not be written: {0}
de: XML konnte nicht geschrieben werden: {0}
fr: Impossible d'écrire le XML : {0}

tr: XML içe aktarıldı ({} görev).{}
en: XML imported ({0} {0:task|tasks}).{1}
de: XML importiert ({0} {0:Vorgang|Vorgänge}).{1}
fr: XML importé ({0} {0:tâche|tâches}).{1}

tr: XML içe aktarma hatası: {}
en: XML could not be imported: {0}
de: XML konnte nicht importiert werden: {0}
fr: Impossible d'importer le XML : {0}

tr: .mpp içe aktarıldı ({} görev).{}
en: .mpp imported ({0} {0:task|tasks}).{1}
de: .mpp importiert ({0} {0:Vorgang|Vorgänge}).{1}
fr: .mpp importé ({0} {0:tâche|tâches}).{1}

tr: CSV dışa aktarıldı.
en: CSV exported.
de: CSV exportiert.
fr: CSV exporté.

tr: CSV hatası: {}
en: CSV error: {0}
de: CSV-Fehler: {0}
fr: Erreur CSV : {0}

tr: Çok sayfalı vektör PDF dışa aktarıldı.
en: Multi-page vector PDF exported.
de: Mehrseitiges Vektor-PDF exportiert.
fr: PDF vectoriel multipage exporté.

tr: PDF hatası: {}
en: PDF error: {0}
de: PDF-Fehler: {0}
fr: Erreur PDF : {0}

tr: Yüksek çözünürlüklü PNG dışa aktarıldı.
en: High-resolution PNG exported.
de: Hochauflösendes PNG exportiert.
fr: PNG haute résolution exporté.

tr: PNG hatası: {}
en: PNG error: {0}
de: PNG-Fehler: {0}
fr: Erreur PNG : {0}

tr: Müşteri çıktısı için önce görev ekleyin.
en: Add tasks before creating customer output.
de: Fügen Sie zuerst Vorgänge hinzu, um eine Kundenausgabe zu erstellen.
fr: Ajoutez d'abord des tâches pour créer un document client.

tr: Müşteri çıktısı hazır: maliyet, kaynak ve not içermez.
en: Customer output is ready: it has no costs, resources or notes.
de: Die Kundenausgabe ist fertig: ohne Kosten, Ressourcen und Notizen.
fr: Le document client est prêt : sans coûts, ressources ni notes.

tr: Müşteri çıktısı yazılamadı: {}
en: Customer output could not be written: {0}
de: Die Kundenausgabe konnte nicht geschrieben werden: {0}
fr: Impossible d'écrire le document client : {0}

tr: CSV okunamadı: dosyanın karakter kodlaması tanınmıyor.
en: The CSV could not be read: its character encoding is not recognised.
de: Die CSV-Datei ist nicht lesbar: unbekannte Zeichenkodierung.
fr: CSV illisible : l'encodage des caractères n'est pas reconnu.

tr: Dosyada görev bulunamadı; proje değiştirilmedi.
en: No tasks were found in the file; the project was not changed.
de: In der Datei wurden keine Vorgänge gefunden; das Projekt wurde nicht geändert.
fr: Aucune tâche trouvée dans le fichier ; le projet n'a pas été modifié.

tr: CSV İçe Aktar
en: Import CSV
de: CSV importieren
fr: Importer un CSV

tr: {} görev CSV'den aktarıldı.
en: {0} {0:task|tasks} imported from CSV.
de: {0} {0:Vorgang|Vorgänge} aus CSV importiert.
fr: {0} {0:tâche importée|tâches importées} du CSV.

tr: \n… ve {} sorun daha
en: \n… and {0} more {0:problem|problems}
de: \n… und {0} {0:weiteres Problem|weitere Probleme}
fr: \n… et {0} {0:autre problème|autres problèmes}

tr:  {} hücre kullanılamadı:\n{}{}
en:  {0} {0:cell|cells} could not be used:\n{1}{2}
de:  {0} {0:Zelle konnte|Zellen konnten} nicht verwendet werden:\n{1}{2}
fr:  {0} {0:cellule n'a pas pu être utilisée|cellules n'ont pas pu être utilisées} :\n{1}{2}

tr: CSV okuma hatası: {}
en: CSV could not be read: {0}
de: CSV konnte nicht gelesen werden: {0}
fr: Impossible de lire le CSV : {0}

tr:  Takvimdeki {} yinelenen ya da dönemsel kayıt desteklenmediği için alınmadı.
en:  {0} recurring or seasonal calendar {0:entry was|entries were} skipped because {0:it is|they are} not supported.
de:  {0} {0:wiederkehrender oder saisonaler Kalendereintrag wurde|wiederkehrende oder saisonale Kalendereinträge wurden} nicht übernommen, da nicht unterstützt.
fr:  {0} {0:entrée récurrente ou saisonnière du calendrier a été ignorée, car non prise|entrées récurrentes ou saisonnières du calendrier ont été ignorées, car non prises} en charge.

tr:  Kaynak takvimlerindeki {} özel çalışma saati ya da yinelenen kayıt desteklenmediği için alınmadı.
en:  {0} special working {0:time or recurring entry|times or recurring entries} in resource calendars {0:was|were} skipped because {0:it is|they are} not supported.
de:  {0} {0:besondere Arbeitszeit oder wiederkehrender Eintrag|besondere Arbeitszeiten oder wiederkehrende Einträge} aus Ressourcenkalendern {0:wurde|wurden} nicht übernommen, da nicht unterstützt.
fr:  {0} {0:horaire particulier ou entrée récurrente des calendriers de ressources a été ignoré, car non pris|horaires particuliers ou entrées récurrentes des calendriers de ressources ont été ignorés, car non pris} en charge.

tr: Dosyada görev yok; proje değiştirilmedi.
en: The file has no tasks; the project was not changed.
de: Die Datei enthält keine Vorgänge; das Projekt wurde nicht geändert.
fr: Le fichier ne contient aucune tâche ; le projet n'a pas été modifié.

tr: Proje İçe Aktar
en: Import Project
de: Projekt importieren
fr: Importer un projet


# Updates

tr: GitHub yanıt vermedi (hata {}). Biraz sonra yeniden deneyin.
en: GitHub did not respond (error {0}). Try again in a little while.
de: GitHub hat nicht geantwortet (Fehler {0}). Versuchen Sie es etwas später erneut.
fr: GitHub n'a pas répondu (erreur {0}). Réessayez un peu plus tard.

tr: Yayındaki sürümün bilgileri eksik.
en: The published version is missing information.
de: Die Angaben zur veröffentlichten Version sind unvollständig.
fr: Les informations de la version publiée sont incomplètes.

tr: İndirilen dosya yayınlanan dosyayla eşleşmiyor, bu yüzden kurulmadı.
en: The downloaded file does not match the published one, so it was not installed.
de: Die geladene Datei stimmt nicht mit der veröffentlichten überein und wurde daher nicht installiert.
fr: Le fichier téléchargé ne correspond pas à celui publié ; il n'a donc pas été installé.

tr: İndirilen paket doğrulanamadı, bu yüzden kurulmadı.
en: The downloaded package could not be verified, so it was not installed.
de: Das geladene Paket konnte nicht überprüft werden und wurde daher nicht installiert.
fr: Le paquet téléchargé n'a pas pu être vérifié ; il n'a donc pas été installé.

tr: Paket zamanında açılamadı. Biraz sonra yeniden deneyin.
en: The package took too long to open. Try again in a little while.
de: Das Öffnen des Pakets hat zu lange gedauert. Versuchen Sie es etwas später erneut.
fr: L'ouverture du paquet a pris trop de temps. Réessayez un peu plus tard.

tr: ProjeMAC bulunduğu yerde güncellenemiyor. Uygulamayı Applications klasörüne taşıyıp oradan açın.
en: ProjeMAC cannot be updated where it is. Move the app to the Applications folder and open it from there.
de: ProjeMAC kann an diesem Ort nicht aktualisiert werden. Bewegen Sie die App in den Ordner „Programme“ und öffnen Sie sie dort.
fr: ProjeMAC ne peut pas être mis à jour à cet emplacement. Déplacez l'app dans le dossier Applications et ouvrez-la depuis celui-ci.

tr: ProjeMAC güncel
en: ProjeMAC is up to date
de: ProjeMAC ist aktuell
fr: ProjeMAC est à jour

tr: En yeni sürümü kullanıyorsunuz: {}.
en: You have the latest version: {0}.
de: Sie verwenden die neueste Version: {0}.
fr: Vous utilisez la dernière version : {0}.

tr: bilinmiyor
en: unknown
de: unbekannt
fr: inconnue

tr: Güncelleme denetlenemedi
en: Could not check for updates
de: Suche nach Updates fehlgeschlagen
fr: Impossible de rechercher les mises à jour

tr: ProjeMAC {} hazır
en: ProjeMAC {0} is available
de: ProjeMAC {0} ist verfügbar
fr: ProjeMAC {0} est disponible

tr: Kullandığınız sürüm: {}. Güncelleme indirilip doğrulanır; kurmadan önce yeniden sorulur.
en: You have version {0}. The update is downloaded and verified; you are asked again before it is installed.
de: Sie verwenden Version {0}. Das Update wird geladen und überprüft; vor der Installation werden Sie noch einmal gefragt.
fr: Vous utilisez la version {0}. La mise à jour est téléchargée et vérifiée ; une confirmation vous est demandée avant l'installation.

tr: Güncellemeyi İndir
en: Download Update
de: Update laden
fr: Télécharger la mise à jour

tr: Daha Sonra
en: Later
de: Später
fr: Plus tard

tr: Bu Sürümü Atla
en: Skip This Version
de: Diese Version überspringen
fr: Ignorer cette version

tr: Güncelleme kurulamıyor
en: The update cannot be installed
de: Das Update kann nicht installiert werden
fr: La mise à jour ne peut pas être installée

tr: Güncelleme yapılamadı
en: The update failed
de: Das Update ist fehlgeschlagen
fr: La mise à jour a échoué

tr: Güncelleme kurulmaya hazır
en: The update is ready to install
de: Das Update ist bereit zur Installation
fr: La mise à jour est prête à être installée

tr: Onaylarsanız ProjeMAC kapanır, yeni sürüm kurulur ve uygulama yeniden açılır.
en: If you agree, ProjeMAC quits, the new version is installed and the app reopens.
de: Wenn Sie zustimmen, wird ProjeMAC beendet, die neue Version installiert und die App wieder geöffnet.
fr: Si vous acceptez, ProjeMAC se ferme, la nouvelle version est installée et l'app se rouvre.

tr: Kur ve Yeniden Başlat
en: Install and Restart
de: Installieren und neu starten
fr: Installer et redémarrer

tr: Güncelleme tamamlanamadı
en: The update was not completed
de: Das Update wurde nicht abgeschlossen
fr: La mise à jour n'a pas abouti

tr: ProjeMAC {} kurulamadı, önceki sürüm duruyor. Yeni sürümü indirme sayfasından kurabilirsiniz.
en: ProjeMAC {0} could not be installed; the previous version is still in place. You can install the new version from the download page.
de: ProjeMAC {0} konnte nicht installiert werden; die vorherige Version ist weiterhin vorhanden. Sie können die neue Version über die Download-Seite installieren.
fr: ProjeMAC {0} n'a pas pu être installé ; la version précédente est toujours en place. Vous pouvez installer la nouvelle version depuis la page de téléchargement.

tr: Tamam
en: OK
de: OK
fr: OK

tr: İndirme Sayfasını Aç
en: Open Download Page
de: Download-Seite öffnen
fr: Ouvrir la page de téléchargement

tr: ProjeMAC {} indiriliyor…
en: Downloading ProjeMAC {0}…
de: ProjeMAC {0} wird geladen …
fr: Téléchargement de ProjeMAC {0}…

tr: Vazgeç
en: Cancel
de: Abbrechen
fr: Annuler

tr: Güncelleme
en: Update
de: Update
fr: Mise à jour

tr: Güncellemeleri Kontrol Et…
en: Check for Updates…
de: Nach Updates suchen …
fr: Rechercher les mises à jour…

tr: Güncellemeleri Otomatik Denetle
en: Check for Updates Automatically
de: Automatisch nach Updates suchen
fr: Rechercher automatiquement les mises à jour


# Calendar

tr: Takvim bulunamadı.
en: No calendar was found.
de: Es wurde kein Kalender gefunden.
fr: Aucun calendrier trouvé.

tr: Çalışma Takvimi
en: Working Calendar
de: Arbeitskalender
fr: Calendrier de travail

tr: Takvim güncellendi. Proje bitişi: {}
en: Calendar updated. Project finish: {0}
de: Kalender aktualisiert. Projektende: {0}
fr: Calendrier mis à jour. Fin du projet : {0}

tr: Takvim güncellendi.
en: Calendar updated.
de: Kalender aktualisiert.
fr: Calendrier mis à jour.

tr: Pazartesi
en: Monday
de: Montag
fr: Lundi

tr: Salı
en: Tuesday
de: Dienstag
fr: Mardi

tr: Çarşamba
en: Wednesday
de: Mittwoch
fr: Mercredi

tr: Perşembe
en: Thursday
de: Donnerstag
fr: Jeudi

tr: Cuma
en: Friday
de: Freitag
fr: Vendredi

tr: Cumartesi
en: Saturday
de: Samstag
fr: Samedi

tr: Pazar
en: Sunday
de: Sonntag
fr: Dimanche

tr: Bitiş, başlangıçtan sonra olmalı.
en: The end must be after the start.
de: Das Ende muss nach dem Anfang liegen.
fr: La fin doit être après le début.

tr: Mola, çalışma saatlerinin içinde olmalı.
en: The break must be within the working hours.
de: Die Pause muss innerhalb der Arbeitszeit liegen.
fr: La pause doit être comprise dans les heures de travail.

tr: Yarım Gün Tatil
en: Half-Day Holiday
de: Halber Feiertag
fr: Demi-journée fériée

tr: Yarım gün ({}'e kadar)
en: Half day (until {0})
de: Halber Tag (bis {0})
fr: Demi-journée (jusqu'à {0})

tr: Tam gün
en: Full day
de: Ganzer Tag
fr: Journée entière

tr: Bir ad yazın.
en: Enter a name.
de: Geben Sie einen Namen ein.
fr: Saisissez un nom.

tr: Son gün, ilk günden önce olamaz.
en: The last day cannot be before the first day.
de: Der letzte Tag darf nicht vor dem ersten liegen.
fr: Le dernier jour ne peut pas précéder le premier.

tr: Bir kayıt en fazla bir yıl sürebilir.
en: An entry can last one year at most.
de: Ein Eintrag kann höchstens ein Jahr dauern.
fr: Une entrée peut durer un an au maximum.

tr: Çalışmanın bittiği saati seçin.
en: Choose the time work ends.
de: Wählen Sie die Uhrzeit, zu der die Arbeit endet.
fr: Choisissez l'heure de fin du travail.

tr: En az bir çalışma günü seçin.
en: Choose at least one working day.
de: Wählen Sie mindestens einen Arbeitstag.
fr: Choisissez au moins un jour ouvré.

tr: Bölüm
en: Section
de: Bereich
fr: Section

tr: Çalışma Saatleri
en: Working Hours
de: Arbeitszeiten
fr: Heures de travail

tr: Tatiller ve Özel Günler
en: Holidays and Special Days
de: Feiertage und besondere Tage
fr: Jours fériés et spéciaux

tr: Kaydet
en: Save
de: Sichern
fr: Enregistrer

tr: Çalışma
en: Work
de: Arbeit
fr: Travail

tr: Mola
en: Break
de: Pause
fr: Pause

tr: Toplam
en: Total
de: Summe
fr: Total

tr: {} başlangıç
en: {0} start
de: {0} Anfang
fr: {0} début

tr: {} bitiş
en: {0} end
de: {0} Ende
fr: {0} fin

tr: {} molası
en: {0} break
de: {0} Pause
fr: {0} pause

tr: {} mola başlangıcı
en: {0} break start
de: {0} Pausenanfang
fr: {0} début de pause

tr: {} mola bitişi
en: {0} break end
de: {0} Pausenende
fr: {0} fin de pause

tr: Mola yok
en: No break
de: Keine Pause
fr: Pas de pause

tr: Diğer günlere uygula
en: Apply to other days
de: Auf andere Tage anwenden
fr: Appliquer aux autres jours

tr: Çalışılmıyor
en: Not working
de: Arbeitsfrei
fr: Non travaillé

tr: {} sa
en: {0} h
de: {0} Std.
fr: {0} h

tr: {} sa {} dk
en: {0} h {1} min
de: {0} Std. {1} Min.
fr: {0} h {1} min

tr: Haftada {}. Süre yazarken "1g", {} demektir.
en: {0} per week. In a duration, "1d" means {1}.
de: {0} pro Woche. {1} entsprechen der Dauer „1T“.
fr: {0} par semaine. Dans une durée, « 1j » signifie {1}.

tr:  Gün olarak girilmiş süreler aynı kalır: 3 günlük görev yine 3 gün sürer, toplam saati değişir.
en:  Durations entered in days stay the same: a 3-day task still takes 3 days, but its total hours change.
de:  In Tagen eingegebene Dauern bleiben gleich: Ein 3-Tage-Vorgang dauert weiterhin 3 Tage, nur die Gesamtstunden ändern sich.
fr:  Les durées saisies en jours ne changent pas : une tâche de 3 jours dure toujours 3 jours, mais son total d'heures change.

tr: Ad
en: Name
de: Name
fr: Nom

tr: Tarih
en: Date
de: Datum
fr: Date

tr: Düzenle…
en: Edit…
de: Bearbeiten …
fr: Modifier…

tr: Sil
en: Delete
de: Löschen
fr: Supprimer

tr: Tatil Yok
en: No Holidays
de: Keine Feiertage
fr: Aucun jour férié

tr: Gün Ekle…
en: Add Day…
de: Tag hinzufügen …
fr: Ajouter un jour…

tr: Tüm Yıllar
en: All Years
de: Alle Jahre
fr: Toutes les années

tr: Örn. Yıllık izin
en: E.g. Annual leave
de: Z. B. Jahresurlaub
fr: Ex. Congés annuels

tr: Örn. Şirket tatili
en: E.g. Company holiday
de: Z. B. Betriebsferien
fr: Ex. Fermeture de l'entreprise

tr: Tam Gün
en: Full Day
de: Ganzer Tag
fr: Journée entière

tr: Yarım Gün
en: Half Day
de: Halber Tag
fr: Demi-journée

tr: İlk Gün
en: First Day
de: Erster Tag
fr: Premier jour

tr: Son Gün
en: Last Day
de: Letzter Tag
fr: Dernier jour

tr: Çalışma Bitişi
en: Work Ends
de: Arbeitsende
fr: Fin du travail

tr: Hafta sonuna denk gelse de olağan saatlerle çalışılır.
en: Work follows the usual hours, even on a weekend.
de: Es wird zu den üblichen Zeiten gearbeitet, auch am Wochenende.
fr: Le travail suit les horaires habituels, même le week-end.

tr: Ekle
en: Add
de: Hinzufügen
fr: Ajouter


# Editing tasks: messages and undo names

tr: WBS\tGörev Adı\tSüre\tBaşlangıç\tBitiş\t%
en: WBS\tTask Name\tDuration\tStart\tFinish\t%
de: PSP\tVorgangsname\tDauer\tAnfang\tEnde\t%
fr: WBS\tNom de la tâche\tDurée\tDébut\tFin\t%

tr: Kes
en: Cut
de: Ausschneiden
fr: Couper

tr: Kopyala
en: Copy
de: Kopieren
fr: Copier

tr: Yapıştır
en: Paste
de: Einfügen
fr: Coller

tr: Yukarı Taşı
en: Move Up
de: Nach oben
fr: Monter

tr: Aşağı Taşı
en: Move Down
de: Nach unten
fr: Descendre

tr: Görevi Taşı
en: Move Task
de: Vorgang verschieben
fr: Déplacer la tâche

tr: Çoğalt
en: Duplicate
de: Duplizieren
fr: Dupliquer

tr:  (kopya)
en:  (copy)
de:  (Kopie)
fr:  (copie)

tr: Başlangıç Değiştir
en: Change Start
de: Anfang ändern
fr: Modifier le début

tr:  Önceki kısıt ({}) kaldırıldı.
en:  The previous constraint ({0}) was removed.
de:  Die bisherige Einschränkung ({0}) wurde entfernt.
fr:  La contrainte précédente ({0}) a été supprimée.

tr: Başlangıç {} oldu: yazılan gün tatil ya da öncüller veya proje başlangıcı izin vermiyor.{}
en: The start became {0}: the day entered is not a working day, or the predecessors or the project start do not allow it.{1}
de: Der Anfang ist jetzt {0}: Der eingegebene Tag ist arbeitsfrei, oder die Vorgänger bzw. der Projektanfang lassen ihn nicht zu.{1}
fr: Le début est devenu {0} : le jour saisi est chômé, ou les prédécesseurs ou le début du projet ne le permettent pas.{1}

tr: Bitiş, başlangıçtan ({}) önce olamaz.
en: The finish cannot be before the start ({0}).
de: Das Ende darf nicht vor dem Anfang ({0}) liegen.
fr: La fin ne peut pas précéder le début ({0}).

tr: {} tatil; bitiş {} olarak kaldı.
en: {0} is not a working day; the finish stays {1}.
de: {0} ist arbeitsfrei; das Ende bleibt {1}.
fr: Le {0} est chômé ; la fin reste le {1}.

tr: {} tatil; bitiş {} oldu.
en: {0} is not a working day; the finish became {1}.
de: {0} ist arbeitsfrei; das Ende ist jetzt {1}.
fr: Le {0} est chômé ; la fin est devenue le {1}.

tr: Geri alındı
en: Undone
de: Widerrufen
fr: Annulé

tr: Yinelendi
en: Redone
de: Wiederholt
fr: Rétabli

tr: Proje tam okunamadı, değişiklikler kaydedilmeyecek: {}
en: The project could not be read completely, so changes will not be saved: {0}
de: Das Projekt konnte nicht vollständig gelesen werden, Änderungen werden nicht gesichert: {0}
fr: Le projet n'a pas pu être lu entièrement, les modifications ne seront pas enregistrées : {0}

tr: Değişiklikler kaydedilemedi: {}
en: Changes could not be saved: {0}
de: Änderungen konnten nicht gesichert werden: {0}
fr: Impossible d'enregistrer les modifications : {0}

tr: Örnek Projeyi Yükle
en: Load Sample Project
de: Beispielprojekt laden
fr: Charger le projet d'exemple

tr: Örnek proje yüklendi. Kaldırmak için ⌘Z.
en: Sample project loaded. Press ⌘Z to remove it.
de: Beispielprojekt geladen. Mit ⌘Z wieder entfernen.
fr: Projet d'exemple chargé. ⌘Z pour le retirer.

tr: Görev Ekle
en: Add Task
de: Vorgang hinzufügen
fr: Ajouter une tâche

tr: Yeni Görev {}
en: New Task {0}
de: Neuer Vorgang {0}
fr: Nouvelle tâche {0}

tr: Kilometre Taşı
en: Milestone
de: Meilenstein
fr: Jalon

tr: Yeni Özet Görev
en: New Summary Task
de: Neuer Sammelvorgang
fr: Nouvelle tâche récapitulative

tr: Eklenen görev süzgece uymadığı için süzgeç kapatıldı.
en: The filter was turned off because it would hide the new task.
de: Der Filter wurde ausgeschaltet, weil er den neuen Vorgang ausblenden würde.
fr: Le filtre a été désactivé, car il masquerait la nouvelle tâche.

tr: Görev Sil
en: Delete Task
de: Vorgang löschen
fr: Supprimer la tâche

tr: Girintile
en: Indent
de: Tiefer stufen
fr: Abaisser

tr: Çıkıntıla
en: Outdent
de: Höher stufen
fr: Hausser

tr: Görev adı boş olamaz.
en: The task name cannot be empty.
de: Der Vorgangsname darf nicht leer sein.
fr: Le nom de la tâche ne peut pas être vide.

tr: Ad Değiştir
en: Rename
de: Umbenennen
fr: Renommer

tr: Süre anlaşılamadı ya da çok uzun: {}. Örnek: 5g, 4s, 2hf, 30dk
en: Duration not understood or too long: {0}. Examples: 5d, 4h, 2w, 30min
de: Dauer nicht verstanden oder zu lang: {0}. Beispiele: 5T, 4h, 2W, 30min
fr: Durée non comprise ou trop longue : {0}. Exemples : 5j, 4h, 2sem, 30min

tr: Süre Değiştir
en: Change Duration
de: Dauer ändern
fr: Modifier la durée

tr: Süre Güncelle
en: Update Duration
de: Dauer aktualisieren
fr: Mettre à jour la durée

tr: Tarih Taşı
en: Move Date
de: Termin verschieben
fr: Déplacer la date

tr: {} o güne taşınamıyor: gün tatil ya da öncüller, kısıt veya proje başlangıcı izin vermiyor.
en: {0} cannot be moved to that day: it is not a working day, or the predecessors, the constraint or the project start do not allow it.
de: {0} kann nicht auf diesen Tag verschoben werden: Er ist arbeitsfrei, oder Vorgänger, Einschränkung bzw. Projektanfang lassen ihn nicht zu.
fr: {0} ne peut pas être déplacée à ce jour : il est chômé, ou les prédécesseurs, la contrainte ou le début du projet ne le permettent pas.

tr: Başlangıç {} oldu: öncüller veya proje başlangıcı izin vermiyor.
en: The start became {0}: the predecessors or the project start do not allow an earlier day.
de: Der Anfang ist jetzt {0}: Die Vorgänger oder der Projektanfang lassen keinen früheren Tag zu.
fr: Le début est devenu {0} : les prédécesseurs ou le début du projet ne permettent pas un jour plus tôt.

tr: Önceki kısıt ({}) kaldırıldı.
en: The previous constraint ({0}) was removed.
de: Die bisherige Einschränkung ({0}) wurde entfernt.
fr: La contrainte précédente ({0}) a été supprimée.

tr: Yüzde anlaşılamadı: {}. 0 ile 100 arasında bir sayı yazın.
en: Percentage not understood: {0}. Enter a number from 0 to 100.
de: Prozentwert nicht verstanden: {0}. Geben Sie eine Zahl von 0 bis 100 ein.
fr: Pourcentage non compris : {0}. Saisissez un nombre de 0 à 100.

tr: Tutar anlaşılamadı: {}. Örnek: 1.500,50
en: Amount not understood: {0}. Example: 1,500.50
de: Betrag nicht verstanden: {0}. Beispiel: 1.500,50
fr: Montant non compris : {0}. Exemple : 1 500,50

tr: İlerleme Güncelle
en: Update Progress
de: Fortschritt aktualisieren
fr: Mettre à jour l'avancement

tr: Planlama Modu
en: Scheduling Mode
de: Planungsmodus
fr: Mode de planification

tr: Görev Güncelle
en: Update Task
de: Vorgang aktualisieren
fr: Mettre à jour la tâche

tr: Öncül anlaşılamadı: {}. Örnek: 2, 3SS+2g
en: Predecessor not understood: {0}. Example: 2, 3SS+2d
de: Vorgänger nicht verstanden: {0}. Beispiel: 2, 3SS+2T
fr: Prédécesseur non compris : {0}. Exemple : 2, 3SS+2j

tr: Öncül olarak kullanılamaz: {}. satır
en: Row {0} cannot be used as a predecessor.
de: Zeile {0} kann nicht als Vorgänger verwendet werden.
fr: La ligne {0} ne peut pas servir de prédécesseur.

tr: Öncül Güncelle
en: Update Predecessors
de: Vorgänger aktualisieren
fr: Mettre à jour les prédécesseurs

tr: Görev Bağla
en: Link Tasks
de: Vorgänge verknüpfen
fr: Lier les tâches

tr: Bağı Kaldır
en: Remove Link
de: Verknüpfung entfernen
fr: Supprimer le lien

tr: Çakışma Çöz
en: Resolve Conflict
de: Konflikt lösen
fr: Résoudre le conflit

tr: Döngüsel bağımlılık kaldırıldı.
en: Circular dependency removed.
de: Zirkuläre Abhängigkeit entfernt.
fr: Dépendance circulaire supprimée.

tr: Kısıt kaldırıldı.
en: Constraint removed.
de: Einschränkung entfernt.
fr: Contrainte supprimée.

tr: Görev artık otomatik planlanıyor.
en: The task is now scheduled automatically.
de: Der Vorgang wird jetzt automatisch geplant.
fr: La tâche est désormais planifiée automatiquement.

tr: Baseline Kaydet
en: Save Baseline
de: Basisplan sichern
fr: Enregistrer la référence

tr: Ana Baseline
en: Main Baseline
de: Haupt-Basisplan
fr: Référence principale

tr: Yeni baseline öncekinin yerine kaydedildi. Geri almak için ⌘Z.
en: The new baseline replaced the previous one. Press ⌘Z to undo.
de: Der neue Basisplan hat den bisherigen ersetzt. Mit ⌘Z widerrufen.
fr: La nouvelle référence a remplacé la précédente. ⌘Z pour annuler.

tr: Ana Baseline (Slot 0) kaydedildi.
en: Main baseline (slot 0) saved.
de: Haupt-Basisplan (Platz 0) gesichert.
fr: Référence principale (emplacement 0) enregistrée.

tr: Kaydedilmiş baseline yok.
en: There is no saved baseline.
de: Es ist kein Basisplan gesichert.
fr: Aucune référence enregistrée.

tr: Baseline Temizle
en: Clear Baseline
de: Basisplan löschen
fr: Effacer la référence

tr: Baseline temizlendi. Geri almak için ⌘Z.
en: Baseline cleared. Press ⌘Z to undo.
de: Basisplan gelöscht. Mit ⌘Z widerrufen.
fr: Référence effacée. ⌘Z pour annuler.


# Resources

tr: Kaynak Ekle
en: Add Resource
de: Ressource hinzufügen
fr: Ajouter la ressource

tr: {} eklendi, ancak aynı adda bir kaynak zaten vardı. Geri almak için ⌘Z.
en: {0} was added, but a resource with the same name already existed. Press ⌘Z to undo.
de: {0} wurde hinzugefügt, aber eine Ressource mit diesem Namen gab es bereits. Mit ⌘Z widerrufen.
fr: {0} a été ajoutée, mais une ressource du même nom existait déjà. ⌘Z pour annuler.

tr: Kaynak eklendi: {}
en: Resource added: {0}
de: Ressource hinzugefügt: {0}
fr: Ressource ajoutée : {0}

tr: Kaynak Düzenle
en: Edit Resource
de: Ressource bearbeiten
fr: Modifier la ressource

tr: Kaynak Sil
en: Delete Resource
de: Ressource löschen
fr: Supprimer la ressource

tr: {} silindi{}. Geri almak için ⌘Z.
en: {0} deleted{1}. Press ⌘Z to undo.
de: {0} gelöscht{1}. Mit ⌘Z widerrufen.
fr: {0} supprimé{1}. ⌘Z pour annuler.

tr: , {} atama kaldırıldı
en: , {0} {0:assignment|assignments} removed
de: , {0} {0:Zuordnung|Zuordnungen} entfernt
fr: , {0} {0:affectation retirée|affectations retirées}

tr: Atama Miktarı
en: Assignment Amount
de: Zuordnungsmenge
fr: Quantité affectée

tr: İzinler
en: Leave
de: Abwesenheiten
fr: Congés

tr:  ve {} görev daha
en:  and {0} more {0:task|tasks}
de:  und {0} {0:weiterer Vorgang|weitere Vorgänge}
fr:  et {0} {0:autre tâche|autres tâches}

tr: izinli
en: on leave
de: abwesend
fr: en congé

tr: {} yük
en: {0} load
de: {0} Auslastung
fr: charge de {0}

tr: Aşırı yük ya da izin çakışması yok.
en: There are no overloads or leave conflicts.
de: Es gibt keine Überlastungen oder Abwesenheitskonflikte.
fr: Aucune surcharge ni conflit de congés.

tr: Dengeleme sırasında proje değişti; komutu yeniden çalıştırın.
en: The project changed during leveling; run the command again.
de: Das Projekt wurde während des Kapazitätsabgleichs geändert; führen Sie den Befehl erneut aus.
fr: Le projet a changé pendant le nivellement ; relancez la commande.

tr: Dengeli bir çizelge bulunamadı; hiçbir görev değiştirilmedi.
en: No balanced schedule was found; no task was changed.
de: Es wurde kein ausgeglichener Zeitplan gefunden; kein Vorgang wurde geändert.
fr: Aucun planning équilibré trouvé ; aucune tâche n'a été modifiée.

tr: Çakışan görevler kaydırılamıyor: başlamış, elle planlanmış, sabit tarihli ya da tek başına kapasiteyi aşıyor.
en: The conflicting tasks cannot be moved: they have started, are scheduled manually, have a fixed date, or exceed the capacity on their own.
de: Die kollidierenden Vorgänge lassen sich nicht verschieben: Sie haben begonnen, sind manuell geplant, haben einen festen Termin oder überschreiten allein die Kapazität.
fr: Les tâches en conflit ne peuvent pas être décalées : elles ont commencé, sont planifiées manuellement, ont une date fixe ou dépassent à elles seules la capacité.

tr: Kaynakları Dengele
en: Level Resources
de: Kapazitätsabgleich
fr: Niveler les ressources

tr: {} görev kaydırıldı.
en: {0} {0:task|tasks} moved.
de: {0} {0:Vorgang|Vorgänge} verschoben.
fr: {0} {0:tâche décalée|tâches décalées}.

tr:  Proje bitişi aynı kaldı.
en:  The project finish stayed the same.
de:  Das Projektende ist gleich geblieben.
fr:  La fin du projet n'a pas changé.

tr:  Proje bitişi {} → {}.
en:  Project finish {0} → {1}.
de:  Projektende {0} → {1}.
fr:  Fin du projet {0} → {1}.

tr:  {} çakışma kaldı; görevleri kaydırılamıyor.
en:  {0} {0:conflict remains; its|conflicts remain; their} tasks cannot be moved.
de:  {0} {0:Konflikt bleibt|Konflikte bleiben}; die Vorgänge lassen sich nicht verschieben.
fr:  {0} {0:conflit subsiste|conflits subsistent} ; leurs tâches ne peuvent pas être décalées.

tr:  Yeni tarih çakışmaları var.
en:  There are new date conflicts.
de:  Es gibt neue Terminkonflikte.
fr:  Il y a de nouveaux conflits de dates.

tr:  Geri almak için ⌘Z.
en:  Press ⌘Z to undo.
de:  Mit ⌘Z widerrufen.
fr:  ⌘Z pour annuler.

tr: Kaynak Ata
en: Assign Resource
de: Ressource zuordnen
fr: Affecter une ressource

tr: {} atandı.
en: {0} assigned.
de: {0} zugeordnet.
fr: {0} : affectation ajoutée.

tr: Atamayı Kaldır
en: Remove Assignment
de: Zuordnung entfernen
fr: Retirer l'affectation

tr: {} – İzinler
en: {0} – Leave
de: {0} – Abwesenheiten
fr: {0} – Congés

tr: İzin Yok
en: No Leave
de: Keine Abwesenheiten
fr: Aucun congé

tr: Bu kaynağın çalışmayacağı günleri ekleyin.
en: Add the days this resource will not work.
de: Fügen Sie die Tage hinzu, an denen diese Ressource nicht arbeitet.
fr: Ajoutez les jours où cette ressource ne travaille pas.

tr: İzin Ekle…
en: Add Leave…
de: Abwesenheit hinzufügen …
fr: Ajouter un congé…

tr: Yıllık izin
en: Annual leave
de: Jahresurlaub
fr: Congés annuels

tr: Bu günlere denk gelen görevler uyarılır. "Kaynakları Dengele" onları izin sonrasına erteler.
en: Tasks that fall on these days are flagged. "Level Resources" delays them until after the leave.
de: Vorgänge an diesen Tagen werden markiert. „Kapazitätsabgleich“ verschiebt sie hinter die Abwesenheit.
fr: Les tâches tombant sur ces jours sont signalées. « Niveler les ressources » les repousse après le congé.

tr: {} anlaşılamadı: {}
en: {0} not understood: {1}
de: {0} nicht verstanden: {1}
fr: {0} : valeur non comprise : {1}

tr: Ücret
en: Rate
de: Kostensatz
fr: Taux

tr: Kullanım başı ücret
en: Cost per use
de: Kosten pro Einsatz
fr: Coût par utilisation

tr: Kapasite
en: Capacity
de: Kapazität
fr: Capacité

tr: Kaynak Adı (ör. Kıdemli Mühendis)
en: Resource name (e.g. Senior Engineer)
de: Ressourcenname (z. B. Senior Engineer)
fr: Nom de la ressource (ex. Ingénieur senior)

tr: Saat veya birim başına ücret
en: Rate per hour or unit
de: Kostensatz pro Stunde oder Einheit
fr: Taux par heure ou par unité

tr: Kullanım Başına
en: Per Use
de: Pro Einsatz
fr: Par utilisation

tr: Her atamada bir kez eklenen ücret
en: Cost added once for each assignment
de: Kosten, die je Zuordnung einmal anfallen
fr: Coût ajouté une fois par affectation

tr: Maks %
en: Max %
de: Max. %
fr: Max %

tr: Kapasite: bir kişi 100, üç kişilik ekip 300
en: Capacity: one person is 100, a team of three is 300
de: Kapazität: eine Person 100, ein Dreierteam 300
fr: Capacité : une personne 100, une équipe de trois 300

tr: Toplam Proje Maliyeti: {}
en: Total Project Cost: {0}
de: Gesamtkosten des Projekts: {0}
fr: Coût total du projet : {0}

tr: Kaynak Adı
en: Resource Name
de: Ressourcenname
fr: Nom de la ressource

tr: Kapasite %
en: Capacity %
de: Kapazität %
fr: Capacité %

tr: Ücret ({})
en: Rate ({0})
de: Kostensatz ({0})
fr: Taux ({0})

tr: Kullanım Başı
en: Per Use
de: Pro Einsatz
fr: Par utilis.

tr: Atama
en: Tasks
de: Zuordn.
fr: Tâches

tr: Kaynak Yok
en: No Resources
de: Keine Ressourcen
fr: Aucune ressource

tr: Yukarıdan bir kişi, malzeme veya maliyet kalemi ekleyin.
en: Add a person, material or cost item above.
de: Fügen Sie oben eine Person, ein Material oder einen Kostenposten hinzu.
fr: Ajoutez ci-dessus une personne, un matériel ou un poste de coût.

tr: İşgücü
en: Work
de: Arbeit
fr: Travail

tr: Malzeme
en: Material
de: Material
fr: Matériel

tr: Kullanım başı
en: Per use
de: Pro Einsatz
fr: Par utilisation

tr: /sa
en: /h
de: /Std.
fr: /h

tr: /birim
en: /unit
de: /Einh.
fr: /unité

tr: İzin günlerini düzenle
en: Edit leave days
de: Abwesenheitstage bearbeiten
fr: Modifier les jours de congé

tr: Kaynağı Sil
en: Delete Resource
de: Ressource löschen
fr: Supprimer la ressource

tr: Görevleri Göster
en: Show Tasks
de: Vorgänge anzeigen
fr: Afficher les tâches


# Ribbon, views and menus

tr: Dil
en: Language
de: Sprache
fr: Langue

tr: Dil: {}
en: Language: {0}
de: Sprache: {0}
fr: Langue : {0}

tr: Dil: Türkçe. macOS'in kendi eklediği bazı menü satırları ve dosya pencereleri, uygulama yeniden açıldığında değişir.
en: Language: English. Some menu items added by macOS and its file panels change when the app is reopened.
de: Sprache: Deutsch. Einige von macOS ergänzte Menüeinträge und die Dateifenster ändern sich nach dem nächsten Öffnen der App.
fr: Langue : français. Certains éléments de menu ajoutés par macOS et ses fenêtres de fichiers changent à la réouverture de l'app.

tr: Sistem
en: System
de: System
fr: Système

tr: Açık
en: Light
de: Hell
fr: Clair

tr: Karanlık
en: Dark
de: Dunkel
fr: Sombre

tr: Görünüm Modu
en: Appearance
de: Erscheinungsbild
fr: Apparence

tr: Görünüm Modu: {}
en: Appearance: {0}
de: Erscheinungsbild: {0}
fr: Apparence : {0}

tr: Görev
en: Task
de: Vorgang
fr: Tâche

tr: Kaynak
en: Resource
de: Ressource
fr: Ressource

tr: Proje
en: Project
de: Projekt
fr: Projet

tr: Görünüm
en: View
de: Ansicht
fr: Affichage

tr: Biçim
en: Format
de: Format
fr: Format

tr: Dashboard
en: Dashboard
de: Dashboard
fr: Tableau de bord

tr: Gantt Şeması
en: Gantt Chart
de: Gantt-Diagramm
fr: Diagramme de Gantt

tr: Tracking Gantt
en: Tracking Gantt
de: Gantt: Überwachung
fr: Gantt suivi

tr: Kaynak Sayfası
en: Resource Sheet
de: Ressourcentabelle
fr: Tableau des ressources

tr: Gün
en: Day
de: Tag
fr: Jour

tr: Hafta
en: Week
de: Woche
fr: Semaine

tr: Ay
en: Month
de: Monat
fr: Mois

tr: Çeyrek
en: Quarter
de: Quartal
fr: Trimestre

tr: Yıl
en: Year
de: Jahr
fr: Année

tr: Tümü
en: All
de: Alle
fr: Toutes

tr: Kritik Görevler
en: Critical Tasks
de: Kritische Vorgänge
fr: Tâches critiques

tr: Tamamlanmamışlar
en: Incomplete Tasks
de: Offene Vorgänge
fr: Tâches inachevées

tr: Kilometre Taşları
en: Milestones
de: Meilensteine
fr: Jalons

tr: Proje Ayarları
en: Project Settings
de: Projekteinstellungen
fr: Réglages du projet

tr: Proje Ayarları: {}
en: Project Settings: {0}
de: Projekteinstellungen: {0}
fr: Réglages du projet : {0}

tr: Komut Paleti
en: Command Palette
de: Befehlspalette
fr: Palette de commandes

tr: Geri Al
en: Undo
de: Widerrufen
fr: Annuler

tr: Yinele
en: Redo
de: Wiederholen
fr: Rétablir

tr: Geri Al (⌘Z)
en: Undo (⌘Z)
de: Widerrufen (⌘Z)
fr: Annuler (⌘Z)

tr: Yinele (⌘⇧Z)
en: Redo (⌘⇧Z)
de: Wiederholen (⌘⇧Z)
fr: Rétablir (⌘⇧Z)

tr: Detay Paneli (⌘I)
en: Details Panel (⌘I)
de: Detailbereich (⌘I)
fr: Panneau de détails (⌘I)

tr: Şeridi Genişlet
en: Expand Ribbon
de: Menüband erweitern
fr: Développer le ruban

tr: Şeridi Daralt
en: Collapse Ribbon
de: Menüband reduzieren
fr: Réduire le ruban

tr: Kilometre Taşı Ekle
en: Add Milestone
de: Meilenstein hinzufügen
fr: Ajouter un jalon

tr: Özet Görev Ekle
en: Add Summary Task
de: Sammelvorgang hinzufügen
fr: Ajouter une tâche récapitulative

tr: Görevi Sil
en: Delete Task
de: Vorgang löschen
fr: Supprimer la tâche

tr: Pano
en: Clipboard
de: Zwischenablage
fr: Presse-papiers

tr: Kes (⌘X)
en: Cut (⌘X)
de: Ausschneiden (⌘X)
fr: Couper (⌘X)

tr: Kopyala (⌘C)
en: Copy (⌘C)
de: Kopieren (⌘C)
fr: Copier (⌘C)

tr: Yapıştır (⌘V)
en: Paste (⌘V)
de: Einfügen (⌘V)
fr: Coller (⌘V)

tr: Sıralama
en: Arrange
de: Anordnen
fr: Organisation

tr: Yukarı Taşı (⌃⌘↑)
en: Move Up (⌃⌘↑)
de: Nach oben (⌃⌘↑)
fr: Monter (⌃⌘↑)

tr: Aşağı Taşı (⌃⌘↓)
en: Move Down (⌃⌘↓)
de: Nach unten (⌃⌘↓)
fr: Descendre (⌃⌘↓)

tr: Çoğalt (⌘D)
en: Duplicate (⌘D)
de: Duplizieren (⌘D)
fr: Dupliquer (⌘D)

tr: Tümünü Daralt
en: Collapse All
de: Alle reduzieren
fr: Tout réduire

tr: Tümünü Genişlet
en: Expand All
de: Alle erweitern
fr: Tout développer

tr: Hiyerarşi & Bağ
en: Hierarchy & Links
de: Hierarchie & Verknüpfung
fr: Hiérarchie et liens

tr: Girintile (Tab)
en: Indent (Tab)
de: Tiefer stufen (Tab)
fr: Abaisser (Tab)

tr: Çıkıntıla (⇧Tab)
en: Outdent (⇧Tab)
de: Höher stufen (⇧Tab)
fr: Hausser (⇧Tab)

tr: Üstteki Görevle Bağla (⌘L)
en: Link to Task Above (⌘L)
de: Mit Vorgang darüber verknüpfen (⌘L)
fr: Lier à la tâche du dessus (⌘L)

tr: Üstteki Görevle Bağla
en: Link to Task Above
de: Mit Vorgang darüber verknüpfen
fr: Lier à la tâche du dessus

tr: İlerleme
en: Progress
de: Fortschritt
fr: Avancement

tr: Planlama: Manuel
en: Scheduling: Manual
de: Planung: Manuell
fr: Planification : manuelle

tr: Planlama: Otomatik
en: Scheduling: Automatic
de: Planung: Automatisch
fr: Planification : automatique

tr: Görev Bilgisi
en: Task Information
de: Vorgangsinformationen
fr: Informations sur la tâche

tr: Kaynak Yönetimi
en: Resource Management
de: Ressourcenverwaltung
fr: Gestion des ressources

tr: Detaydan Ata
en: Assign in Details
de: In Details zuordnen
fr: Affecter (détails)

tr: Aşırı yüklü görevleri, kaynakları boşalana kadar erteler
en: Delays overloaded tasks until their resources are free
de: Verschiebt überlastete Vorgänge, bis ihre Ressourcen frei sind
fr: Repousse les tâches en surcharge jusqu'à ce que leurs ressources soient libres

tr: Takvim & Baseline
en: Calendar & Baseline
de: Kalender & Basisplan
fr: Calendrier et référence

tr: Yeniden Hesapla
en: Recalculate
de: Neu berechnen
fr: Recalculer

tr: Maliyet, kaynak ve not içermez
en: Without costs, resources and notes
de: Ohne Kosten, Ressourcen und Notizen
fr: Sans coûts, ressources ni notes

tr: Firma ve Müşteri Bilgileri…
en: Company and Customer Details…
de: Firmen- und Kundendaten …
fr: Informations société et client…

tr: Müşteri Çıktısı ▾
en: Customer Output ▾
de: Kundenausgabe ▾
fr: Document client ▾

tr: Müşteri Çıktısı
en: Customer Output
de: Kundenausgabe
fr: Document client

tr: Müşteriye verilebilecek, maliyet içermeyen çıktılar
en: Output without costs that you can give to the customer
de: Ausgaben ohne Kosten zur Weitergabe an den Kunden
fr: Documents sans coûts à remettre au client

tr: İçe / Dışa Aktar
en: Import / Export
de: Import / Export
fr: Importer / Exporter

tr: XML İçe
en: Import XML
de: XML-Import
fr: Importer XML

tr: XML Dışa
en: Export XML
de: XML-Export
fr: Exporter XML

tr: .mpp İçe
en: Import .mpp
de: .mpp-Import
fr: Importer .mpp

tr: CSV İçe
en: Import CSV
de: CSV-Import
fr: Importer CSV

tr: CSV Dışa
en: Export CSV
de: CSV-Export
fr: Exporter CSV

tr: PDF Baskı
en: Export PDF
de: PDF-Export
fr: Exporter PDF

tr: PNG Çıktı
en: Export PNG
de: PNG-Export
fr: Exporter PNG

tr: CPM Süresi: {} ms
en: CPM time: {0} ms
de: CPM-Zeit: {0} ms
fr: Temps CPM : {0} ms

tr: Görev: {} • Kritik: {} • Tatil: {}
en: Tasks: {0} • Critical: {1} • Holidays: {2}
de: Vorgänge: {0} • Kritisch: {1} • Feiertage: {2}
fr: Tâches : {0} • Critiques : {1} • Jours fériés : {2}

tr: Görünümler
en: Views
de: Ansichten
fr: Affichages

tr: Gantt
en: Gantt
de: Gantt
fr: Gantt

tr: Kaynaklar
en: Resources
de: Ressourcen
fr: Ressources

tr: Zaman Ölçeği (Zoom)
en: Timescale (Zoom)
de: Zeitskala (Zoom)
fr: Échelle de temps (zoom)

tr: Filtre
en: Filter
de: Filter
fr: Filtre

tr: Gantt Biçimi
en: Gantt Format
de: Gantt-Format
fr: Format du Gantt

tr: Kritik Yol
en: Critical Path
de: Kritischer Weg
fr: Chemin critique

tr: Bolluk (Slack)
en: Slack
de: Pufferzeit
fr: Marge

tr: Baseline Çubuğu
en: Baseline Bar
de: Basisplanbalken
fr: Barre de référence

tr: WBS Kodları
en: WBS Codes
de: PSP-Codes
fr: Codes WBS

tr: Bugün Çizgisi
en: Today Line
de: Heute-Linie
fr: Ligne du jour

tr: Maliyet, kaynak ve kritik yol içermez
en: Without costs, resources and critical path
de: Ohne Kosten, Ressourcen und kritischen Weg
fr: Sans coûts, ressources ni chemin critique

tr: Müşteri Özeti ▾
en: Customer Summary ▾
de: Kundenübersicht ▾
fr: Synthèse client ▾

tr: Müşteri Özeti
en: Customer Summary
de: Kundenübersicht
fr: Synthèse client

tr: Bu sayfanın müşteriye verilebilecek, maliyet içermeyen çıktısı
en: This page without costs, to give to the customer
de: Diese Seite ohne Kosten zur Weitergabe an den Kunden
fr: Cette page sans coûts, à remettre au client

tr: Kartlardaki görevlere tıklayınca Gantt'ta açılır.
en: Click a task in a card to open it in the Gantt chart.
de: Klicken Sie in einer Karte auf einen Vorgang, um ihn im Gantt-Diagramm zu öffnen.
fr: Cliquez sur une tâche d'une carte pour l'ouvrir dans le Gantt.

tr: Durum Özeti
en: Status Summary
de: Statusübersicht
fr: Synthèse d'avancement

tr: Durum Özeti: {}…
en: Status Summary: {0}…
de: Statusübersicht: {0} …
fr: Synthèse d'avancement : {0}…

tr: {}…
en: {0}…
de: {0} …
fr: {0}…

tr: Henüz görev yok
en: No tasks yet
de: Noch keine Vorgänge
fr: Aucune tâche pour l'instant

tr: İlk görevi ekleyin veya Proje sekmesinden bir dosya içe aktarın.
en: Add the first task or import a file from the Project tab.
de: Fügen Sie den ersten Vorgang hinzu oder importieren Sie eine Datei über den Tab „Projekt“.
fr: Ajoutez la première tâche ou importez un fichier depuis l'onglet Projet.

tr: Altına Görev Ekle
en: Add Task Below
de: Vorgang darunter hinzufügen
fr: Ajouter une sous-tâche

tr: Seçilenleri Sırayla Bağla
en: Link Selected in Order
de: Auswahl der Reihe nach verknüpfen
fr: Lier la sélection dans l'ordre

tr: Genişlet
en: Expand
de: Erweitern
fr: Développer

tr: Daralt
en: Collapse
de: Reduzieren
fr: Réduire

tr: {} Görevi Sil
en: Delete {0} Tasks
de: {0} Vorgänge löschen
fr: Supprimer {0} tâches

tr: Alt Görevlerle Birlikte Sil
en: Delete with Subtasks
de: Mit Teilvorgängen löschen
fr: Supprimer avec les sous-tâches

tr: Maliyetsiz Müşteri Çıktısı
en: Customer Output Without Costs
de: Kundenausgabe ohne Kosten
fr: Document client sans coûts

tr: Çizelge çakışması
en: Schedule conflict
de: Terminkonflikt
fr: Conflit de planning

tr: Kısıt: {}{}
en: Constraint: {0}{1}
de: Einschränkung: {0}{1}
fr: Contrainte : {0}{1}

tr: Bugün
en: Today
de: Heute
fr: Aujourd'hui


# Command palette

tr: Yeni Görev Ekle
en: Add New Task
de: Neuen Vorgang hinzufügen
fr: Ajouter une nouvelle tâche

tr: Komut • Görev
en: Command • Task
de: Befehl • Vorgang
fr: Commande • Tâche

tr: Komut • Proje
en: Command • Project
de: Befehl • Projekt
fr: Commande • Projet

tr: Komut • Takvim
en: Command • Calendar
de: Befehl • Kalender
fr: Commande • Calendrier

tr: Komut • Kaynak
en: Command • Resource
de: Befehl • Ressource
fr: Commande • Ressource

tr: Proje Ayarları (Ad, Başlangıç, Para Birimi)
en: Project Settings (Name, Start, Currency)
de: Projekteinstellungen (Name, Anfang, Währung)
fr: Réglages du projet (nom, début, devise)

tr: Çalışma Takvimi (Çalışma Saatleri, Tatiller)
en: Working Calendar (Working Hours, Holidays)
de: Arbeitskalender (Arbeitszeiten, Feiertage)
fr: Calendrier de travail (heures, jours fériés)

tr: Kaynakları Dengele (Aşırı Yükü Gider)
en: Level Resources (Resolve Overloads)
de: Kapazitätsabgleich (Überlastung beheben)
fr: Niveler les ressources (résoudre les surcharges)

tr: Baseline Kaydet (Slot 0)
en: Save Baseline (Slot 0)
de: Basisplan sichern (Platz 0)
fr: Enregistrer la référence (emplacement 0)

tr: Kritik Yolu Göster / Gizle
en: Show / Hide Critical Path
de: Kritischen Weg ein-/ausblenden
fr: Afficher / masquer le chemin critique

tr: PDF Dışa Aktar (Çok Sayfalı Vektör)
en: Export PDF (Multi-Page Vector)
de: PDF exportieren (mehrseitig, Vektor)
fr: Exporter en PDF (vectoriel, multipage)

tr: Baskı • PDF
en: Print • PDF
de: Druck • PDF
fr: Impression • PDF

tr: PNG Dışa Aktar (Retina)
en: Export PNG (Retina)
de: PNG exportieren (Retina)
fr: Exporter en PNG (Retina)

tr: Baskı • PNG
en: Print • PNG
de: Druck • PNG
fr: Impression • PNG

tr: Görünüm: Dashboard
en: View: Dashboard
de: Ansicht: Dashboard
fr: Affichage : Tableau de bord

tr: Görünüm: Gantt Şeması
en: View: Gantt Chart
de: Ansicht: Gantt-Diagramm
fr: Affichage : Diagramme de Gantt

tr: Görünüm: Tracking Gantt
en: View: Tracking Gantt
de: Ansicht: Gantt: Überwachung
fr: Affichage : Gantt suivi

tr: Görünüm: Kaynak Sayfası
en: View: Resource Sheet
de: Ansicht: Ressourcentabelle
fr: Affichage : Tableau des ressources

tr: Firma ve Müşteri Bilgileri (Logo)
en: Company and Customer Details (Logo)
de: Firmen- und Kundendaten (Logo)
fr: Informations société et client (logo)

tr: Müşteri Çıktısı: {}
en: Customer Output: {0}
de: Kundenausgabe: {0}
fr: Document client : {0}

tr: Maliyetsiz • Müşteri
en: Without Costs • Customer
de: Ohne Kosten • Kunde
fr: Sans coûts • Client

tr: Müşteri Durum Özeti: {}
en: Customer Status Summary: {0}
de: Statusübersicht für Kunden: {0}
fr: Synthèse d'avancement client : {0}

tr: Görev • {} • {}
en: Task • {0} • {1}
de: Vorgang • {0} • {1}
fr: Tâche • {0} • {1}

tr: Komut, görünüm veya görev ara...
en: Search commands, views or tasks...
de: Befehle, Ansichten oder Vorgänge suchen ...
fr: Rechercher une commande, un affichage ou une tâche...


# Company and customer

tr: Firma ve Müşteri Bilgileri
en: Company and Customer Details
de: Firmen- und Kundendaten
fr: Informations société et client

tr: Firma Adı
en: Company Name
de: Firmenname
fr: Nom de la société

tr: Seçili logo
en: Selected logo
de: Ausgewähltes Logo
fr: Logo sélectionné

tr: Seç…
en: Choose…
de: Auswählen …
fr: Choisir…

tr: Değiştir…
en: Change…
de: Ändern …
fr: Changer…

tr: Kaldır
en: Remove
de: Entfernen
fr: Retirer

tr: Firmanız
en: Your Company
de: Ihre Firma
fr: Votre société

tr: Müşteri Adı
en: Customer Name
de: Kundenname
fr: Nom du client

tr: Yalnızca bu projede kullanılır.
en: Used only in this project.
de: Wird nur in diesem Projekt verwendet.
fr: Utilisé uniquement dans ce projet.

tr: Logo bu Mac'e kaydedilemedi.
en: The logo could not be saved on this Mac.
de: Das Logo konnte nicht auf diesem Mac gesichert werden.
fr: Le logo n'a pas pu être enregistré sur ce Mac.


# Dashboard

tr: Proje Durum Özeti · {}
en: Project Status Summary · {0}
de: Projektstatus · {0}
fr: Synthèse d'avancement du projet · {0}

tr: Sayfa çizilemedi.
en: The page could not be drawn.
de: Die Seite konnte nicht gezeichnet werden.
fr: La page n'a pas pu être dessinée.

tr: {}{} gün
en: {0}{1} {1:day|days}
de: {0}{1} {1:Tag|Tage}
fr: {0}{1} {1:jour|jours}

tr: Gösterilecek veri yok
en: Nothing to show yet
de: Noch keine Daten
fr: Aucune donnée à afficher

tr: Görev ekledikçe projenin durumu burada özetlenir.
en: The project status is summarised here as you add tasks.
de: Sobald Sie Vorgänge hinzufügen, erscheint hier der Projektstatus.
fr: L'état du projet est résumé ici à mesure que vous ajoutez des tâches.

tr: İlk plan
en: Original plan
de: Ursprungsplan
fr: Plan initial

tr: Baseline
en: Baseline
de: Basisplan
fr: Référence

tr: İlk plana göre
en: Against original plan:
de: Gegenüber Ursprungsplan:
fr: Par rapport au plan initial :

tr: Baseline'a göre
en: Against baseline:
de: Gegenüber Basisplan:
fr: Par rapport à la référence :

tr: Tamamlanan İş
en: Work Completed
de: Erledigte Arbeit
fr: Travail terminé

tr: Kilometre taşları dahil
en: Including milestones
de: Einschließlich Meilensteine
fr: Jalons compris

tr: Sıradaki Kilometre Taşı
en: Next Milestone
de: Nächster Meilenstein
fr: Prochain jalon

tr: Kilometre taşı yok
en: No milestones
de: Keine Meilensteine
fr: Aucun jalon

tr: Hepsi tamamlandı
en: All completed
de: Alle erreicht
fr: Tous atteints

tr: İlerleme Eğrisi
en: Progress Curve
de: Fortschrittskurve
fr: Courbe d'avancement

tr: Takvime göre bitmiş olması gereken iş oranı
en: Share of work that should be finished according to the schedule
de: Anteil der Arbeit, die laut Zeitplan erledigt sein sollte
fr: Part du travail qui devrait être terminée selon le planning

tr: Proje tamamlandı
en: Project completed
de: Projekt abgeschlossen
fr: Projet terminé

tr: {} tarihinde başlıyor
en: Starts on {0}
de: Beginnt am {0}
fr: Commence le {0}

tr: Planın {} puan gerisinde
en: {0} {0:point|points} behind plan
de: {0} {0:Punkt|Punkte} hinter dem Plan
fr: {0} {0:point|points} de retard sur le plan

tr: Planın {} puan önünde
en: {0} {0:point|points} ahead of plan
de: {0} {0:Punkt|Punkte} vor dem Plan
fr: {0} {0:point|points} d'avance sur le plan

tr: Plana uygun ilerliyor
en: On track
de: Im Plan
fr: Conforme au plan

tr: Tamamlanma
en: Completion
de: Fertigstellung
fr: Achèvement

tr: {} itibarıyla
en: As of {0}
de: Stand: {0}
fr: Au {0}

tr: Beklenen: {} (ilk plana göre)
en: Expected: {0} (original plan)
de: Erwartet: {0} (Ursprungsplan)
fr: Attendu : {0} (plan initial)

tr: Beklenen: {} (baseline'a göre)
en: Expected: {0} (baseline)
de: Erwartet: {0} (Basisplan)
fr: Attendu : {0} (référence)

tr: Beklenen: {} (takvime göre)
en: Expected: {0} (schedule)
de: Erwartet: {0} (Zeitplan)
fr: Attendu : {0} (planning)

tr: İlk plan ile aynı
en: Same as original plan
de: Wie im Ursprungsplan
fr: Identique au plan initial

tr: Baseline ile aynı
en: Same as baseline
de: Wie im Basisplan
fr: Identique à la référence

tr: Başlangıç: {}
en: Start: {0}
de: Anfang: {0}
fr: Début : {0}

tr: Kalan Süre
en: Time Remaining
de: Restzeit
fr: Temps restant

tr: Bitti
en: Finished
de: Beendet
fr: Terminé

tr: Süre doldu
en: Time is up
de: Zeit abgelaufen
fr: Délai écoulé

tr: {} iş günü
en: {0} working {0:day|days}
de: {0} {0:Arbeitstag|Arbeitstage}
fr: {0} {0:jour ouvré|jours ouvrés}

tr: Bitiş tarihi geçti, açık işler var
en: The finish date has passed with work still open
de: Endtermin überschritten, noch offene Arbeiten
fr: Date de fin dépassée, travaux en cours

tr: Bitişe kadarki çalışma günleri
en: Working days until the finish
de: Arbeitstage bis zum Ende
fr: Jours ouvrés jusqu'à la fin

tr: Baseline'a göre {}{}
en: Against baseline: {0}{1}
de: Gegenüber Basisplan: {0}{1}
fr: Par rapport à la référence : {0}{1}

tr: Toplam Maliyet
en: Total Cost
de: Gesamtkosten
fr: Coût total

tr: Biten işin payı: {}
en: Completed work: {0}
de: Anteil erledigter Arbeit: {0}
fr: Part du travail terminé : {0}

tr: Görevler
en: Tasks
de: Vorgänge
fr: Tâches

tr: ve {} kilometre taşı
en: and {0} {0:milestone|milestones}
de: und {0} {0:Meilenstein|Meilensteine}
fr: et {0} {0:jalon|jalons}

tr: Geciken
en: Late
de: Verspätet
fr: En retard

tr: Bitiş tarihi geçen iş yok
en: No work is past its finish date
de: Kein Endtermin überschritten
fr: Aucune date de fin dépassée

tr: Bitiş tarihi geçti, tamamlanmadı
en: Past the finish date, not completed
de: Endtermin überschritten, nicht erledigt
fr: Date de fin dépassée, non terminé

tr: Açık Kritik İş
en: Open Critical Work
de: Offene kritische Arbeit
fr: Travail critique ouvert

tr: Kritik yolda açık iş yok
en: No open work on the critical path
de: Keine offene Arbeit auf dem kritischen Weg
fr: Aucun travail ouvert sur le chemin critique

tr: Gecikirse bitiş tarihi kayar
en: A delay here moves the finish date
de: Verzug verschiebt das Projektende
fr: Tout retard décale la date de fin

tr: Görev Durumu
en: Task Status
de: Vorgangsstatus
fr: État des tâches

tr: Kilometre taşları dahil, özet görevler hariç
en: With milestones, without summary tasks
de: Mit Meilensteinen, ohne Sammelvorgänge
fr: Avec les jalons, sans les tâches récapitulatives

tr: {} taştan sıradaki {} tanesi
en: The next {1} of {0} milestones
de: Die nächsten {1} von {0} Meilensteinen
fr: Les {1} prochains sur {0} jalons

tr: Gantt'ta göster
en: Show in Gantt chart
de: Im Gantt-Diagramm anzeigen
fr: Afficher dans le Gantt

tr: Bekliyor
en: Pending
de: Ausstehend
fr: En attente

tr: Aşamalar
en: Phases
de: Phasen
fr: Phases

tr: Süreye göre ağırlıklı tamamlanma
en: Completion weighted by duration
de: Fertigstellung, nach Dauer gewichtet
fr: Achèvement pondéré par la durée

tr: Görevleri özet görevler altında topladığınızda aşamalar burada görünür.
en: Phases appear here once you group tasks under summary tasks.
de: Phasen erscheinen hier, sobald Sie Vorgänge unter Sammelvorgängen gruppieren.
fr: Les phases apparaissent ici lorsque vous regroupez des tâches sous des tâches récapitulatives.

tr: {} geciken
en: {0} late
de: {0} verspätet
fr: {0} en retard

tr: ve {} aşama daha
en: and {0} more {0:phase|phases}
de: und {0} weitere {0:Phase|Phasen}
fr: et {0} {0:autre phase|autres phases}

tr: ve {} kaynak daha
en: and {0} more {0:resource|resources}
de: und {0} weitere {0:Ressource|Ressourcen}
fr: et {0} {0:autre ressource|autres ressources}

tr: ve {} uyarı daha
en: and {0} more {0:warning|warnings}
de: und {0} weitere {0:Warnung|Warnungen}
fr: et {0} {0:autre alerte|autres alertes}

tr: Kalan {} kalem
en: {0} other {0:item|items}
de: {0} {0:weiterer Posten|weitere Posten}
fr: {0} {0:autre poste|autres postes}

tr: Maliyet Dağılımı
en: Cost Breakdown
de: Kostenverteilung
fr: Répartition des coûts

tr: Kaynaklara göre
en: By resource
de: Nach Ressourcen
fr: Par ressource

tr: Aşamalara göre
en: By phase
de: Nach Phasen
fr: Par phase

tr: Kaynak ücretleri veya sabit maliyet girildiğinde dağılım burada görünür.
en: The breakdown appears here once resource rates or fixed costs are entered.
de: Die Verteilung erscheint hier, sobald Kostensätze oder feste Kosten eingegeben sind.
fr: La répartition apparaît ici dès que des taux de ressources ou des coûts fixes sont saisis.

tr: Kaynak İş Yükü
en: Resource Workload
de: Ressourcenauslastung
fr: Charge des ressources

tr: Atanan çalışma saatleri
en: Assigned working hours
de: Zugeordnete Arbeitsstunden
fr: Heures de travail affectées

tr: Görevlere işgücü atandığında iş yükü burada görünür.
en: The workload appears here once work resources are assigned to tasks.
de: Die Auslastung erscheint hier, sobald Vorgängen Arbeitsressourcen zugeordnet sind.
fr: La charge apparaît ici dès que des ressources de travail sont affectées aux tâches.

tr: Tamamlanan
en: Completed
de: Erledigt
fr: Terminé

tr: Kalan
en: Remaining
de: Verbleibend
fr: Restant

tr: Çakışma var
en: Conflict
de: Konflikt
fr: Conflit

tr: {} / {} sa
en: {0} / {1} h
de: {0} / {1} Std.
fr: {0} / {1} h

tr: {} iş günü önce başlamalıydı
en: Should have started {0} working {0:day|days} ago
de: Hätte vor {0} {0:Arbeitstag|Arbeitstagen} beginnen sollen
fr: Aurait dû commencer il y a {0} {0:jour ouvré|jours ouvrés}

tr: {} iş günü gecikti
en: {0} working {0:day|days} late
de: {0} {0:Arbeitstag|Arbeitstage} verspätet
fr: {0} {0:jour ouvré|jours ouvrés} de retard

tr: Bitiş tarihi geçti
en: The finish date has passed
de: Endtermin überschritten
fr: Date de fin dépassée

tr: Dikkat Gerektirenler
en: Needs Attention
de: Handlungsbedarf
fr: Points d'attention

tr: Gantt'ta görmek için tıklayın
en: Click to show in the Gantt chart
de: Klicken, um im Gantt-Diagramm anzuzeigen
fr: Cliquez pour afficher dans le Gantt

tr: Geciken iş veya kaynak çakışması yok.
en: No late work or resource conflicts.
de: Keine verspätete Arbeit und keine Ressourcenkonflikte.
fr: Aucun retard ni conflit de ressources.

tr: Güncel takvim
en: Current schedule
de: Aktueller Zeitplan
fr: Planning actuel

tr: Güncel takvim: {}
en: Current schedule: {0}
de: Aktueller Zeitplan: {0}
fr: Planning actuel : {0}

tr: Gerçekleşen (bugün)
en: Actual (today)
de: Tatsächlich (heute)
fr: Réalisé (aujourd'hui)

tr: Beklenen
en: Expected
de: Erwartet
fr: Attendu

tr: Gerçekleşen
en: Actual
de: Tatsächlich
fr: Réalisé

tr: Seri
en: Series
de: Reihe
fr: Série

tr: Güncel
en: Current
de: Aktuell
fr: Actuel

tr: Seçilen
en: Selected
de: Ausgewählt
fr: Sélection

tr: Zamana göre beklenen ilerleme. Bugün beklenen {}, gerçekleşen {}.
en: Expected progress over time. Today {0} is expected, {1} is done.
de: Erwarteter Fortschritt im Zeitverlauf. Heute erwartet: {0}, tatsächlich: {1}.
fr: Avancement attendu dans le temps. Aujourd'hui, attendu : {0}, réalisé : {1}.


# Details panel

tr: Görev Detayı
en: Task Details
de: Vorgangsdetails
fr: Détails de la tâche

tr: {} görev seçili. Buradaki alanlar yalnızca {} numaralı görevi değiştirir.
en: {0} tasks selected. The fields here change only task {1}.
de: {0} Vorgänge ausgewählt. Die Felder hier ändern nur Vorgang {1}.
fr: {0} tâches sélectionnées. Les champs ci-dessous ne modifient que la tâche {1}.

tr: 2FS+1g
en: 2FS+1d
de: 2FS+1T
fr: 2FS+1j

tr: Çizelge
en: Schedule
de: Zeitplan
fr: Planning

tr: Toplam Bolluk
en: Total Slack
de: Gesamte Pufferzeit
fr: Marge totale

tr: Kaynak Atamaları
en: Resource Assignments
de: Ressourcenzuordnungen
fr: Affectations de ressources

tr: Miktar
en: Amount
de: Menge
fr: Quantité

tr: Miktar anlaşılamadı: {}
en: Amount not understood: {0}
de: Menge nicht verstanden: {0}
fr: Quantité non comprise : {0}

tr: Çalışma süresinin yüzdesi
en: Percentage of working time
de: Prozent der Arbeitszeit
fr: Pourcentage du temps de travail

tr: Kullanılan miktar
en: Amount used
de: Verwendete Menge
fr: Quantité utilisée

tr: birim
en: units
de: Einh.
fr: unités

tr: İzin çakışması
en: Leave conflict
de: Abwesenheitskonflikt
fr: Conflit de congés

tr: Aşırı yük
en: Overload
de: Überlastung
fr: Surcharge

tr: Notlar
en: Notes
de: Notizen
fr: Notes

tr: Düzenlemek için bir görev seçin.
en: Select a task to edit it.
de: Wählen Sie einen Vorgang zum Bearbeiten aus.
fr: Sélectionnez une tâche pour la modifier.


# Project settings

tr: Türk Lirası
en: Turkish Lira
de: Türkische Lira
fr: Livre turque

tr: ABD Doları
en: US Dollar
de: US-Dollar
fr: Dollar américain

tr: Euro
en: Euro
de: Euro
fr: Euro

tr: İngiliz Sterlini
en: British Pound
de: Britisches Pfund
fr: Livre sterling

tr: Proje Adı
en: Project Name
de: Projektname
fr: Nom du projet

tr: Başlangıç Tarihi
en: Start Date
de: Anfangstermin
fr: Date de début

tr: Seçilen gün tatil; görevler {} tarihinde başlar.
en: The chosen day is not a working day; tasks start on {0}.
de: Der gewählte Tag ist arbeitsfrei; die Vorgänge beginnen am {0}.
fr: Le jour choisi est chômé ; les tâches commencent le {0}.

tr: Manuel planlanan görevlerin ve tarih kısıtlarının tarihleri değişmez.
en: Manually scheduled tasks and constraint dates do not change.
de: Manuell geplante Vorgänge und Einschränkungstermine ändern sich nicht.
fr: Les tâches planifiées manuellement et les dates de contrainte ne changent pas.

tr: Para Birimi
en: Currency
de: Währung
fr: Devise

tr: Yalnızca birim değişir; girilmiş tutarlar kurla çevrilmez.
en: Only the currency changes; amounts already entered are not converted.
de: Nur die Währung ändert sich; eingegebene Beträge werden nicht umgerechnet.
fr: Seule la devise change ; les montants saisis ne sont pas convertis.

# Popups next to the buttons

tr: Proje adı, başlangıç tarihi ve para birimi
en: Project name, start date and currency
de: Projektname, Anfangstermin und Währung
fr: Nom du projet, date de début et devise

tr: Komutları, görünümleri ve görevleri adıyla bulur
en: Finds commands, views and tasks by name
de: Findet Befehle, Ansichten und Vorgänge nach Namen
fr: Trouve commandes, affichages et tâches par leur nom

tr: Açık, karanlık ya da Mac'in ayarıyla aynı
en: Light, dark or the same as your Mac
de: Hell, dunkel oder wie auf Ihrem Mac
fr: Clair, sombre ou comme votre Mac

tr: Ekranların ve çıktıların dilini değiştirir
en: Changes the language of the screens and exports
de: Ändert die Sprache der Ansichten und Ausgaben
fr: Change la langue des écrans et des documents

tr: Son değişikliği geri alır
en: Reverses the last change
de: Macht die letzte Änderung rückgängig
fr: Annule la dernière modification

tr: Geri alınan değişikliği yeniden uygular
en: Applies the undone change again
de: Wendet die rückgängig gemachte Änderung wieder an
fr: Rétablit la modification annulée

tr: Seçili görevin ayrıntılarını gösterir ya da gizler
en: Shows or hides the details of the selected task
de: Blendet die Details des ausgewählten Vorgangs ein oder aus
fr: Affiche ou masque les détails de la tâche sélectionnée

tr: Sekmenin düğmelerini gösterir
en: Shows the buttons of the tab
de: Zeigt die Schaltflächen der Registerkarte
fr: Affiche les boutons de l'onglet

tr: Düğmeleri gizleyip tabloya yer açar
en: Hides the buttons to make room for the table
de: Blendet die Schaltflächen aus und schafft Platz für die Tabelle
fr: Masque les boutons pour agrandir le tableau

tr: Görev ekleme, taşıma, bağlama ve ilerleme
en: Add, move and link tasks, set progress
de: Vorgänge hinzufügen, verschieben, verknüpfen und Fortschritt setzen
fr: Ajouter, déplacer et lier des tâches, saisir l'avancement

tr: Kişiler, malzemeler, maliyetler ve iş yükü
en: People, materials, costs and workload
de: Personen, Material, Kosten und Auslastung
fr: Personnes, matériel, coûts et charge de travail

tr: Ayarlar, takvim, baseline ve dosya aktarma
en: Settings, calendar, baseline, import and export
de: Einstellungen, Kalender, Basisplan, Import und Export
fr: Réglages, calendrier, référence, import et export

tr: Gantt görünümleri, zaman ölçeği ve filtre
en: Gantt views, timescale and filter
de: Gantt-Ansichten, Zeitskala und Filter
fr: Affichages Gantt, échelle de temps et filtre

tr: Gantt'ta hangi çizgi ve çubukların görüneceği
en: Which lines and bars the Gantt chart shows
de: Welche Linien und Balken das Gantt-Diagramm zeigt
fr: Lignes et barres affichées dans le Gantt

tr: Projenin durumu tek sayfada
en: The state of the project on one page
de: Der Projektstand auf einer Seite
fr: L'état du projet sur une page

tr: Seçili görevin altına yeni bir görev ekler
en: Adds a new task below the selected one
de: Fügt unter dem ausgewählten Vorgang einen neuen ein
fr: Ajoute une tâche sous la tâche sélectionnée

tr: Süresi olmayan önemli bir tarihi işaretler
en: Marks an important date that has no duration
de: Markiert einen wichtigen Termin ohne Dauer
fr: Marque une date importante sans durée

tr: Altındaki görevleri tek başlıkta toplar
en: Groups the tasks below it under one heading
de: Fasst die Vorgänge darunter unter einer Überschrift zusammen
fr: Regroupe les tâches placées dessous sous un même titre

tr: Seçili görevleri alt görevleriyle birlikte siler
en: Deletes the selected tasks with their subtasks
de: Löscht die ausgewählten Vorgänge samt Teilvorgängen
fr: Supprime les tâches sélectionnées et leurs sous-tâches

tr: Seçili görevleri alt görevleriyle birlikte panoya taşır
en: Moves the selected tasks with their subtasks to the clipboard
de: Verschiebt die ausgewählten Vorgänge samt Teilvorgängen in die Zwischenablage
fr: Déplace les tâches sélectionnées et leurs sous-tâches dans le presse-papiers

tr: Seçili görevleri alt görevleriyle birlikte panoya kopyalar
en: Copies the selected tasks with their subtasks to the clipboard
de: Kopiert die ausgewählten Vorgänge samt Teilvorgängen in die Zwischenablage
fr: Copie les tâches sélectionnées et leurs sous-tâches dans le presse-papiers

tr: Panodaki görevleri seçili görevin altına ekler
en: Inserts the tasks from the clipboard below the selected one
de: Fügt die Vorgänge aus der Zwischenablage unter dem ausgewählten ein
fr: Insère les tâches du presse-papiers sous la tâche sélectionnée

tr: Seçili görevi aynı düzeydeki öncekinin üstüne alır
en: Moves the selected task above the previous one on its level
de: Verschiebt den ausgewählten Vorgang vor den vorherigen derselben Ebene
fr: Place la tâche sélectionnée avant la précédente du même niveau

tr: Seçili görevi aynı düzeydeki sonrakinin altına alır
en: Moves the selected task below the next one on its level
de: Verschiebt den ausgewählten Vorgang hinter den nächsten derselben Ebene
fr: Place la tâche sélectionnée après la suivante du même niveau

tr: Seçili görevlerin alt görevleriyle birlikte kopyasını ekler
en: Adds a copy of the selected tasks with their subtasks
de: Fügt eine Kopie der ausgewählten Vorgänge samt Teilvorgängen ein
fr: Ajoute une copie des tâches sélectionnées et de leurs sous-tâches

tr: Bütün özet görevlerin altını gizler
en: Hides everything below the summary tasks
de: Blendet alles unter den Sammelvorgängen aus
fr: Masque le contenu de toutes les tâches récapitulatives

tr: Bütün alt görevleri gösterir
en: Shows all subtasks
de: Zeigt alle Teilvorgänge
fr: Affiche toutes les sous-tâches

tr: Seçili görevi üstündekinin alt görevi yapar
en: Makes the selected task a subtask of the one above
de: Macht den ausgewählten Vorgang zum Teilvorgang des darüberliegenden
fr: Fait de la tâche sélectionnée une sous-tâche de la précédente

tr: Seçili görevi bir üst düzeye çıkarır
en: Moves the selected task up one level
de: Hebt den ausgewählten Vorgang um eine Ebene an
fr: Remonte la tâche sélectionnée d'un niveau

tr: Üstteki görev bitince başlatır; birden çok seçili görevi sırayla bağlar
en: Starts it when the task above finishes; links several selected tasks in order
de: Beginnt nach dem Ende des Vorgangs darüber; verknüpft mehrere ausgewählte der Reihe nach
fr: La démarre à la fin de la tâche précédente ; lie dans l'ordre plusieurs tâches sélectionnées

tr: Seçili görevlerin öncüllerini kaldırır
en: Removes the predecessors of the selected tasks
de: Entfernt die Vorgänger der ausgewählten Vorgänge
fr: Supprime les prédécesseurs des tâches sélectionnées

tr: İlerleme: {}
en: Progress: {0}
de: Fortschritt: {0}
fr: Avancement : {0}

tr: Seçili görevlerin tamamlanan kısmını ayarlar
en: Sets how much of the selected tasks is done
de: Legt fest, wie viel der ausgewählten Vorgänge erledigt ist
fr: Définit la part terminée des tâches sélectionnées

tr: Tarihleri siz belirlersiniz; tıklayınca otomatiğe geçer
en: You set the dates; click to switch to automatic
de: Sie legen die Termine fest; Klick wechselt zu automatisch
fr: Vous fixez les dates ; cliquez pour passer en automatique

tr: Tarihler öncüllere ve takvime göre hesaplanır; tıklayınca manuele geçer
en: Dates follow the predecessors and the calendar; click to switch to manual
de: Termine folgen Vorgängern und Kalender; Klick wechselt zu manuell
fr: Les dates suivent les prédécesseurs et le calendrier ; cliquez pour passer en manuel

tr: Seçili görevin ayrıntı panelini açar
en: Opens the details panel of the selected task
de: Öffnet den Detailbereich des ausgewählten Vorgangs
fr: Ouvre le panneau de détails de la tâche sélectionnée

tr: Kaynakları, ücretleri, izinleri ve yükleri listeler
en: Lists resources, rates, leave and workload
de: Listet Ressourcen, Kostensätze, Abwesenheiten und Auslastung auf
fr: Liste les ressources, taux, congés et charges

tr: Seçili göreve kaynak atamak için ayrıntı panelini açar
en: Opens the details panel to assign resources to the selected task
de: Öffnet den Detailbereich, um dem ausgewählten Vorgang Ressourcen zuzuordnen
fr: Ouvre le panneau de détails pour affecter des ressources à la tâche sélectionnée

tr: Çalışma saatleri, molalar, tatiller ve özel günler
en: Working hours, breaks, holidays and special days
de: Arbeitszeiten, Pausen, Feiertage und besondere Tage
fr: Heures de travail, pauses, jours fériés et spéciaux

tr: Şimdiki planı, sonradan karşılaştırmak için saklar
en: Keeps the current plan to compare with later
de: Bewahrt den aktuellen Plan für spätere Vergleiche auf
fr: Conserve le plan actuel pour le comparer plus tard

tr: Saklanan karşılaştırma planını siler
en: Deletes the plan kept for comparison
de: Löscht den aufbewahrten Vergleichsplan
fr: Supprime le plan conservé pour comparaison

tr: Bütün tarihleri ve kritik yolu yeniden hesaplar
en: Calculates all dates and the critical path again
de: Berechnet alle Termine und den kritischen Weg neu
fr: Recalcule toutes les dates et le chemin critique

tr: MS Project XML dosyasını açar; projedeki görevlerin yerine geçer
en: Opens an MS Project XML file; it replaces the tasks in the project
de: Öffnet eine MS-Project-XML-Datei; sie ersetzt die Vorgänge im Projekt
fr: Ouvre un fichier XML MS Project ; il remplace les tâches du projet

tr: Projeyi MS Project'in açabildiği XML olarak kaydeder
en: Saves the project as XML that MS Project can open
de: Sichert das Projekt als XML, das MS Project öffnen kann
fr: Enregistre le projet en XML lisible par MS Project

tr: MS Project dosyasını açar; ayrıca kurulan dönüştürücü gerekir
en: Opens an MS Project file; needs the separately installed converter
de: Öffnet eine MS-Project-Datei; benötigt den separat installierten Konverter
fr: Ouvre un fichier MS Project ; nécessite le convertisseur installé séparément

tr: Excel'den kaydedilen CSV'deki görevleri projeye ekler
en: Adds the tasks of a CSV file saved from Excel to the project
de: Fügt dem Projekt die Vorgänge einer aus Excel gesicherten CSV-Datei hinzu
fr: Ajoute au projet les tâches d'un fichier CSV enregistré depuis Excel

tr: Görevleri Excel'de açılan bir tablo olarak kaydeder
en: Saves the tasks as a table that opens in Excel
de: Sichert die Vorgänge als Tabelle für Excel
fr: Enregistre les tâches dans un tableau lisible par Excel

tr: Tabloyu ve Gantt'ı baskıya hazır sayfalar olarak kaydeder
en: Saves the table and Gantt chart as pages ready to print
de: Sichert Tabelle und Gantt-Diagramm als druckfertige Seiten
fr: Enregistre le tableau et le Gantt en pages prêtes à imprimer

tr: Tabloyu ve Gantt'ı tek bir görsel olarak kaydeder
en: Saves the table and Gantt chart as one image
de: Sichert Tabelle und Gantt-Diagramm als ein Bild
fr: Enregistre le tableau et le Gantt en une seule image

tr: Görev tablosu ve zaman çizelgesi
en: Task table and timeline
de: Vorgangstabelle und Zeitachse
fr: Tableau des tâches et chronologie

tr: Planı baseline ile karşılaştırır ve gecikmeleri gösterir
en: Compares the plan with the baseline and shows delays
de: Vergleicht den Plan mit dem Basisplan und zeigt Verzögerungen
fr: Compare le plan à la référence et montre les retards

tr: Gantt'ta bir sütunun ne kadar süreyi gösterdiği
en: How much time one column of the Gantt chart covers
de: Wie viel Zeit eine Spalte im Gantt-Diagramm umfasst
fr: Durée représentée par une colonne du Gantt

tr: Tabloda ve Gantt'ta yalnızca seçilen türdeki görevleri gösterir
en: Shows only the chosen kind of tasks in the table and Gantt chart
de: Zeigt in Tabelle und Gantt-Diagramm nur die gewählte Art von Vorgängen
fr: N'affiche que le type de tâches choisi dans le tableau et le Gantt

tr: Gecikirse projenin bitişini erteleyen görevleri vurgular
en: Highlights tasks whose delay moves the project finish
de: Hebt Vorgänge hervor, deren Verzug das Projektende verschiebt
fr: Met en évidence les tâches dont le retard décale la fin du projet

tr: Bir görevin bitişi geciktirmeden ne kadar kayabileceğini çizer
en: Draws how far a task can slip without delaying the finish
de: Zeichnet, wie weit sich ein Vorgang ohne Verzug des Endes verschieben kann
fr: Trace de combien une tâche peut glisser sans retarder la fin

tr: Saklanan planı her görevin altında gri çubukla gösterir
en: Shows the saved plan as a gray bar below each task
de: Zeigt den gesicherten Plan als grauen Balken unter jedem Vorgang
fr: Affiche le plan enregistré en barre grise sous chaque tâche

tr: Görevlerin sıra düzenini gösteren numaralar (1.2.3)
en: Numbers that show the task hierarchy (1.2.3)
de: Nummern, die die Gliederung der Vorgänge zeigen (1.2.3)
fr: Numéros indiquant la hiérarchie des tâches (1.2.3)

tr: Gantt'ta bugünü dikey çizgiyle işaretler
en: Marks today with a vertical line in the Gantt chart
de: Markiert den heutigen Tag mit einer senkrechten Linie
fr: Marque aujourd'hui d'une ligne verticale dans le Gantt

tr: Paneli Kapat
en: Close Panel
de: Bereich schließen
fr: Fermer le panneau

tr: Komut Paletini Kapat
en: Close Command Palette
de: Befehlspalette schließen
fr: Fermer la palette de commandes

tr: Soldaki bilgilerle listeye yeni kaynak ekler
en: Adds a resource with the details on the left
de: Fügt eine Ressource mit den Angaben links hinzu
fr: Ajoute une ressource avec les informations à gauche

tr: Aşırı yüke yol açan görevleri Gantt'ta seçer
en: Selects the tasks that cause the overload in the Gantt chart
de: Wählt die Vorgänge, die die Überlastung verursachen, im Gantt-Diagramm aus
fr: Sélectionne dans le Gantt les tâches à l'origine de la surcharge

tr: Kaynağı ve görevlerdeki atamalarını siler
en: Deletes the resource and its assignments
de: Löscht die Ressource und ihre Zuordnungen
fr: Supprime la ressource et ses affectations

tr: Kaynağı bu görevden çıkarır
en: Takes the resource off this task
de: Entfernt die Ressource von diesem Vorgang
fr: Retire la ressource de cette tâche

tr: Denemek için hazır görev ve kaynaklarla dolu bir proje
en: A project filled with tasks and resources to try out
de: Ein Projekt mit fertigen Vorgängen und Ressourcen zum Ausprobieren
fr: Un projet rempli de tâches et de ressources pour essayer

tr: Bu günün saatlerini öteki çalışma günlerine kopyalar
en: Copies the hours of this day to the other working days
de: Übernimmt die Zeiten dieses Tages für die anderen Arbeitstage
fr: Copie les heures de ce jour vers les autres jours travaillés

tr: Tatil, yarım gün ya da ek çalışma günü ekler
en: Adds a holiday, a half day or an extra working day
de: Fügt einen Feiertag, halben Tag oder zusätzlichen Arbeitstag hinzu
fr: Ajoute un jour férié, une demi-journée ou un jour travaillé

tr: Listede seçili günü değiştirir
en: Changes the day selected in the list
de: Ändert den in der Liste ausgewählten Tag
fr: Modifie le jour sélectionné dans la liste

tr: Listede seçili günleri siler
en: Deletes the days selected in the list
de: Löscht die in der Liste ausgewählten Tage
fr: Supprime les jours sélectionnés dans la liste

tr: Kaynağın çalışmayacağı günleri ekler
en: Adds days on which the resource does not work
de: Fügt Tage hinzu, an denen die Ressource nicht arbeitet
fr: Ajoute des jours où la ressource ne travaille pas

tr: Logoyu çıktılardan kaldırır
en: Removes the logo from the exports
de: Entfernt das Logo aus den Ausgaben
fr: Retire le logo des documents

tr: Önerilen çözümü uygular; ⌘Z ile geri alınabilir
en: Applies the suggested fix; ⌘Z undoes it
de: Wendet die vorgeschlagene Lösung an; ⌘Z macht sie rückgängig
fr: Applique la solution proposée ; ⌘Z l'annule

tr: Projenin ilk görevini oluşturur
en: Creates the first task of the project
de: Legt den ersten Vorgang des Projekts an
fr: Crée la première tâche du projet

# Menu bar item

tr: Aç
en: Open
de: Öffnen
fr: Ouvrir

tr: Çık
en: Quit
de: Beenden
fr: Quitter

# First launch

tr: ProjeMAC'e hoş geldiniz
en: Welcome to ProjeMAC
de: Willkommen bei ProjeMAC
fr: Bienvenue dans ProjeMAC

tr: Uygulamanın dilini seçin. Sonra üst şeritteki küre düğmesinden değiştirebilirsiniz.
en: Choose the language of the app. You can change it later with the globe button in the top strip.
de: Wählen Sie die Sprache der App. Später können Sie sie über die Globus-Taste in der oberen Leiste ändern.
fr: Choisissez la langue de l'app. Vous pourrez la changer avec le bouton globe de la barre supérieure.

tr: Devam
en: Continue
de: Weiter
fr: Continuer

# Feedback by e-mail

tr: Hata Bildir
en: Report a Bug
de: Fehler melden
fr: Signaler un bug

tr: Öneride Bulun
en: Make a Suggestion
de: Vorschlag machen
fr: Faire une suggestion

tr: [Hata] {} - {}
en: [Bug] {0} - {1}
de: [Fehler] {0} - {1}
fr: [Bug] {0} - {1}

tr: [Öneri] {} - {}
en: [Suggestion] {0} - {1}
de: [Vorschlag] {0} - {1}
fr: [Suggestion] {0} - {1}

tr: Ne oldu?\n\n\nNe olmasını bekliyordunuz?\n\n\nHatayı yeniden oluşturmak için adımlar:\n1. \n2. \n3. \n
en: What happened?\n\n\nWhat did you expect to happen?\n\n\nSteps to reproduce the bug:\n1. \n2. \n3. \n
de: Was ist passiert?\n\n\nWas haben Sie erwartet?\n\n\nSchritte, um den Fehler nachzustellen:\n1. \n2. \n3. \n
fr: Que s'est-il passé ?\n\n\nÀ quoi vous attendiez-vous ?\n\n\nÉtapes pour reproduire le bug :\n1. \n2. \n3. \n

tr: Öneriniz nedir?\n\n\nHangi işinizi kolaylaştırır?\n\n\nŞu anda bunu nasıl yapıyorsunuz?\n\n
en: What do you suggest?\n\n\nWhat would it make easier for you?\n\n\nHow do you do this today?\n\n
de: Was schlagen Sie vor?\n\n\nWas würde es Ihnen erleichtern?\n\n\nWie machen Sie das heute?\n\n
fr: Que suggérez-vous ?\n\n\nQu'est-ce que cela vous faciliterait ?\n\n\nComment faites-vous aujourd'hui ?\n\n

tr: ProjeMAC sürümü: {}
en: ProjeMAC version: {0}
de: ProjeMAC-Version: {0}
fr: Version de ProjeMAC : {0}

tr: macOS sürümü: {}
en: macOS version: {0}
de: macOS-Version: {0}
fr: Version de macOS : {0}

tr: E-posta uygulaması açılamadı
en: The mail app could not be opened
de: Das Mail-Programm konnte nicht geöffnet werden
fr: Impossible d'ouvrir l'app de messagerie

tr: Bize şu adresten yazabilirsiniz: {}
en: You can write to us at: {0}
de: Sie können uns hier schreiben: {0}
fr: Vous pouvez nous écrire à : {0}

tr: Adresi Kopyala
en: Copy Address
de: Adresse kopieren
fr: Copier l'adresse

# Menu bar

tr: Dosya
en: File
de: Ablage
fr: Fichier

tr: Düzen
en: Edit
de: Bearbeiten
fr: Édition

tr: Pencere
en: Window
de: Fenster
fr: Fenêtre

tr: Yardım
en: Help
de: Hilfe
fr: Aide

tr: Araçlar
en: Tools
de: Werkzeuge
fr: Outils

tr: ProjeMAC Hakkında
en: About ProjeMAC
de: Über ProjeMAC
fr: À propos de ProjeMAC

tr: Ayarlar…
en: Settings…
de: Einstellungen …
fr: Réglages…

tr: ProjeMAC'i Gizle
en: Hide ProjeMAC
de: ProjeMAC ausblenden
fr: Masquer ProjeMAC

tr: Diğerlerini Gizle
en: Hide Others
de: Andere ausblenden
fr: Masquer les autres

tr: Tümünü Göster
en: Show All
de: Alle einblenden
fr: Tout afficher

tr: ProjeMAC'ten Çık
en: Quit ProjeMAC
de: ProjeMAC beenden
fr: Quitter ProjeMAC

tr: Yeni
en: New
de: Neu
fr: Nouveau

tr: Aç…
en: Open…
de: Öffnen …
fr: Ouvrir…

tr: Menüyü Temizle
en: Clear Menu
de: Einträge löschen
fr: Effacer le menu

tr: Tümünü Kapat
en: Close All
de: Alle schließen
fr: Tout fermer

tr: Farklı Kaydet…
en: Save As…
de: Sichern unter …
fr: Enregistrer sous…

tr: Geri Dön
en: Revert To
de: Zurücksetzen auf
fr: Revenir à

tr: Kaydedilene Dön
en: Revert to Saved
de: Zurücksetzen auf gesicherte Version
fr: Revenir à la version enregistrée

tr: Son Kullanılanı Aç
en: Open Recent
de: Benutzte Dokumente
fr: Ouvrir l’élément récent

tr: Kapat
en: Close
de: Schließen
fr: Fermer

tr: Yeniden Adlandır…
en: Rename…
de: Umbenennen …
fr: Renommer…

tr: Taşı…
en: Move To…
de: Bewegen …
fr: Déplacer vers…

tr: Tümünü Seç
en: Select All
de: Alles auswählen
fr: Tout sélectionner

tr: Simge Durumuna Küçült
en: Minimize
de: Im Dock ablegen
fr: Placer dans le Dock

tr: Büyüt
en: Zoom
de: Zoomen
fr: Réduire/agrandir

tr: Tümünü Öne Getir
en: Bring All to Front
de: Alle nach vorne bringen
fr: Tout ramener au premier plan

tr: İçe Aktar
en: Import
de: Importieren
fr: Importer

tr: Dışa Aktar
en: Export
de: Exportieren
fr: Exporter

tr: Görevi Çoğalt
en: Duplicate Task
de: Vorgang duplizieren
fr: Dupliquer la tâche

tr: Zaman Ölçeğini Yakınlaştır
en: Zoom In Timescale
de: Zeitskala vergrößern
fr: Agrandir l'échelle de temps

tr: Zaman Ölçeğini Uzaklaştır
en: Zoom Out Timescale
de: Zeitskala verkleinern
fr: Réduire l'échelle de temps

tr: Detay Paneli
en: Details Panel
de: Detailbereich
fr: Panneau de détails

tr: ProjeMAC Yardım
en: ProjeMAC Help
de: ProjeMAC-Hilfe
fr: Aide ProjeMAC

# About and license

tr: Kaynak kodu erişilebilir yazılım, PolyForm Noncommercial License 1.0.0 ile lisanslanmıştır.
en: Source-available software, licensed under the PolyForm Noncommercial License 1.0.0.
de: Software mit einsehbarem Quellcode, lizenziert unter der PolyForm Noncommercial License 1.0.0.
fr: Logiciel à code source accessible, sous licence PolyForm Noncommercial License 1.0.0.

tr: Ticari kullanım için önceden yazılı izin gerekir: {}
en: Commercial use requires prior written permission: {0}
de: Die kommerzielle Nutzung erfordert eine vorherige schriftliche Genehmigung: {0}
fr: L'utilisation commerciale nécessite une autorisation écrite préalable : {0}

tr: Lisans
en: License
de: Lizenz
fr: Licence

tr: Üçüncü taraf bildirimleri
en: Third-party notices
de: Hinweise zu Drittanbietern
fr: Mentions des tiers

tr: Sürüm {} (derleme {})
en: Version {0} (build {1})
de: Version {0} (Build {1})
fr: Version {0} (build {1})

tr: Proje planlarını Mac'inizde hazırlamak ve izlemek için yerel proje yönetimi uygulaması.
en: A native project management app for preparing and tracking project plans on your Mac.
de: Eine native Projektmanagement-App zum Erstellen und Verfolgen von Projektplänen auf Ihrem Mac.
fr: Une app native de gestion de projet pour préparer et suivre vos plans sur votre Mac.

tr: Geliştirici
en: Developer
de: Entwickler
fr: Développeur

tr: Marka
en: Brand
de: Marke
fr: Marque

tr: İletişim
en: Contact
de: Kontakt
fr: Contact

tr: Diğer Projelerim
en: My Other Projects
de: Meine anderen Projekte
fr: Mes autres projets

# Errors in plain words

tr: Beklenmeyen bir sorun oluştu. Yeniden deneyin.
en: An unexpected problem occurred. Try again.
de: Ein unerwartetes Problem ist aufgetreten. Versuchen Sie es erneut.
fr: Un problème inattendu est survenu. Réessayez.

tr: Proje verileri okunamadı ya da yazılamadı.
en: The project data could not be read or written.
de: Die Projektdaten konnten nicht gelesen oder geschrieben werden.
fr: Les données du projet n'ont pas pu être lues ou écrites.

tr: İnternet bağlantısı yok ya da kesildi.
en: There is no internet connection, or it was interrupted.
de: Es besteht keine Internetverbindung oder sie wurde unterbrochen.
fr: La connexion Internet est absente ou a été interrompue.

tr: Sunucu zamanında yanıt vermedi. Biraz sonra yeniden deneyin.
en: The server did not respond in time. Try again later.
de: Der Server hat nicht rechtzeitig geantwortet. Versuchen Sie es später erneut.
fr: Le serveur n'a pas répondu à temps. Réessayez plus tard.

tr: Sunucuya ulaşılamadı. İnternet bağlantınızı denetleyin.
en: The server could not be reached. Check your internet connection.
de: Der Server ist nicht erreichbar. Prüfen Sie Ihre Internetverbindung.
fr: Le serveur est injoignable. Vérifiez votre connexion Internet.

tr: Sunucuyla güvenli bağlantı kurulamadı.
en: A secure connection to the server could not be established.
de: Es konnte keine sichere Verbindung zum Server hergestellt werden.
fr: La connexion sécurisée au serveur n'a pas pu être établie.

tr: Bağlantı kurulamadı. Biraz sonra yeniden deneyin.
en: The connection failed. Try again later.
de: Die Verbindung ist fehlgeschlagen. Versuchen Sie es später erneut.
fr: La connexion a échoué. Réessayez plus tard.

tr: Dosya adı kullanılamıyor. Başka bir ad seçin.
en: This file name cannot be used. Choose another name.
de: Dieser Dateiname kann nicht verwendet werden. Wählen Sie einen anderen Namen.
fr: Ce nom de fichier ne peut pas être utilisé. Choisissez-en un autre.

tr: Dosya açılamayacak kadar büyük.
en: The file is too large to open.
de: Die Datei ist zu groß, um geöffnet zu werden.
fr: Le fichier est trop volumineux pour être ouvert.

tr: Diskte yeterli boş alan yok.
en: There is not enough free space on the disk.
de: Auf dem Volume ist nicht genügend Speicherplatz frei.
fr: L'espace libre sur le disque est insuffisant.

tr: Dosyaya ya da klasöre erişim izni yok. Başka bir yer seçin.
en: You do not have permission to access the file or folder. Choose another location.
de: Sie haben keine Zugriffsrechte für die Datei oder den Ordner. Wählen Sie einen anderen Ort.
fr: Vous n'avez pas l'autorisation d'accéder au fichier ou au dossier. Choisissez un autre emplacement.

tr: Dosya ya da klasör bulunamadı.
en: The file or folder was not found.
de: Die Datei oder der Ordner wurde nicht gefunden.
fr: Le fichier ou le dossier est introuvable.

tr: Dosya bozuk ya da bir ProjeMAC projesi değil.
en: The file is damaged or is not a ProjeMAC project.
de: Die Datei ist beschädigt oder kein ProjeMAC-Projekt.
fr: Le fichier est endommagé ou n'est pas un projet ProjeMAC.

tr: İçerik beklenen biçimde değil.
en: The content is not in the expected format.
de: Der Inhalt hat nicht das erwartete Format.
fr: Le contenu n'est pas au format attendu.

tr: Yeni proje oluşturulamadı
en: The new project could not be created
de: Das neue Projekt konnte nicht erstellt werden
fr: Le nouveau projet n'a pas pu être créé

tr: “{}” kaydedilemedi
en: “{0}” could not be saved
de: „{0}“ konnte nicht gesichert werden
fr: « {0} » n'a pas pu être enregistré

tr: Resim oluşturulamadı; proje tek bir resim için çok büyük olabilir. PDF olarak dışa aktarmayı deneyin.
en: The image could not be created; the project may be too large for a single image. Try exporting it as PDF.
de: Das Bild konnte nicht erstellt werden; das Projekt ist möglicherweise zu groß für ein einzelnes Bild. Versuchen Sie den Export als PDF.
fr: L'image n'a pas pu être créée ; le projet est peut-être trop grand pour une seule image. Essayez l'exportation en PDF.

tr: Bu kurulum .mpp dosyalarını doğrudan açamıyor. Dosyayı MS Project'te XML olarak kaydedip o dosyayı içe aktarın.
en: This installation cannot open .mpp files directly. Save the file as XML in MS Project and import that file.
de: Diese Installation kann .mpp-Dateien nicht direkt öffnen. Speichern Sie die Datei in MS Project als XML und importieren Sie diese.
fr: Cette installation ne peut pas ouvrir directement les fichiers .mpp. Enregistrez le fichier au format XML dans MS Project, puis importez-le.

tr: .mpp dosyası okunamadı. Dosyayı MS Project'te XML olarak kaydedip o dosyayı içe aktarın.
en: The .mpp file could not be read. Save the file as XML in MS Project and import that file.
de: Die .mpp-Datei konnte nicht gelesen werden. Speichern Sie die Datei in MS Project als XML und importieren Sie diese.
fr: Le fichier .mpp n'a pas pu être lu. Enregistrez le fichier au format XML dans MS Project, puis importez-le.

# Logos, Excel and printing

tr: Firma Logosu
en: Company Logo
de: Firmenlogo
fr: Logo de la société

tr: Müşteri Logosu
en: Customer Logo
de: Kundenlogo
fr: Logo du client

tr: Logoyu yeni projelerde de kullan
en: Use this logo in new projects too
de: Logo auch in neuen Projekten verwenden
fr: Utiliser aussi ce logo dans les nouveaux projets

tr: Firma adı bu Mac'teki bütün projelerde kullanılır, logo ise bu projeyle saklanır. Logoda firma adı yazıyorsa adı boş bırakabilirsiniz.
en: The company name is used in all projects on this Mac; the logo is stored with this project. You can leave the name empty if the logo contains it.
de: Der Firmenname wird in allen Projekten auf diesem Mac verwendet, das Logo wird mit diesem Projekt gesichert. Enthält das Logo den Namen, können Sie ihn leer lassen.
fr: Le nom de la société est utilisé dans tous les projets de ce Mac ; le logo est enregistré avec ce projet. Si le logo contient le nom, vous pouvez laisser le nom vide.

tr: PDF, PNG, Excel ve yazdırma çıktılarının üstünde görünür.
en: Shown at the top of PDF, PNG, Excel and printed pages.
de: Erscheint oben auf PDF, PNG, Excel und Ausdrucken.
fr: Affiché en haut des PDF, PNG, fichiers Excel et impressions.

tr: PDF, PNG, Excel ve baskıların üstünde görünen görsel
en: The image at the top of PDF, PNG, Excel and printed pages
de: Das Bild oben auf PDF, PNG, Excel und Ausdrucken
fr: L'image en haut des PDF, PNG, fichiers Excel et impressions

tr: Dosya çok büyük. En fazla 20 MB boyutunda bir görsel seçin.
en: The file is too large. Choose an image of at most 20 MB.
de: Die Datei ist zu groß. Wählen Sie ein Bild mit höchstens 20 MB.
fr: Le fichier est trop volumineux. Choisissez une image de 20 Mo au maximum.

tr: Görselin çözünürlüğü çok yüksek. En fazla 100 megapiksel olabilir.
en: The resolution of the image is too high. It can have at most 100 megapixels.
de: Die Auflösung des Bildes ist zu hoch. Erlaubt sind höchstens 100 Megapixel.
fr: La résolution de l'image est trop élevée. Elle peut avoir 100 mégapixels au maximum.

tr: Görsel çok küçük. Uzun kenarı en az 32 piksel olmalı.
en: The image is too small. Its longer side must have at least 32 pixels.
de: Das Bild ist zu klein. Die längere Seite muss mindestens 32 Pixel haben.
fr: L'image est trop petite. Son plus grand côté doit avoir au moins 32 pixels.

tr: Görsel dosyası eksik ya da bozuk.
en: The image file is incomplete or damaged.
de: Die Bilddatei ist unvollständig oder beschädigt.
fr: Le fichier image est incomplet ou endommagé.

tr: Bu dosya kullanılabilir bir görsel değil. PNG, JPEG, HEIC, TIFF, GIF, BMP, WebP, SVG ya da PDF seçin.
en: This file is not a usable image. Choose a PNG, JPEG, HEIC, TIFF, GIF, BMP, WebP, SVG or PDF.
de: Diese Datei ist kein verwendbares Bild. Wählen Sie PNG, JPEG, HEIC, TIFF, GIF, BMP, WebP, SVG oder PDF.
fr: Ce fichier n'est pas une image utilisable. Choisissez un fichier PNG, JPEG, HEIC, TIFF, GIF, BMP, WebP, SVG ou PDF.

tr: Yazdır…
en: Print…
de: Drucken …
fr: Imprimer…

tr: Yazdırılamadı: {}
en: Printing failed: {0}
de: Drucken fehlgeschlagen: {0}
fr: Échec de l'impression : {0}

tr: Excel dosyası dışa aktarıldı.
en: Excel file exported.
de: Excel-Datei exportiert.
fr: Fichier Excel exporté.

tr: Excel dosyası yazılamadı: {}
en: The Excel file could not be written: {0}
de: Die Excel-Datei konnte nicht geschrieben werden: {0}
fr: Le fichier Excel n'a pas pu être écrit : {0}

# Backup and restore

tr: Bu dosya bir ProjeMAC yedeği değil.
en: This file is not a ProjeMAC backup.
de: Diese Datei ist kein ProjeMAC-Backup.
fr: Ce fichier n'est pas une sauvegarde ProjeMAC.

tr: Yedek dosyası eksik ya da bozuk. Hiçbir şey değiştirilmedi.
en: The backup file is incomplete or damaged. Nothing was changed.
de: Die Backup-Datei ist unvollständig oder beschädigt. Es wurde nichts geändert.
fr: Le fichier de sauvegarde est incomplet ou endommagé. Rien n'a été modifié.

tr: Bu yedek ProjeMAC'in daha yeni bir sürümüyle alınmış. Önce uygulamayı güncelleyin.
en: This backup was made with a newer version of ProjeMAC. Update the app first.
de: Dieses Backup wurde mit einer neueren Version von ProjeMAC erstellt. Aktualisieren Sie zuerst die App.
fr: Cette sauvegarde a été créée avec une version plus récente de ProjeMAC. Mettez d'abord l'app à jour.

tr: Bu yedek parola ile korunuyor.
en: This backup is protected by a password.
de: Dieses Backup ist mit einem Passwort geschützt.
fr: Cette sauvegarde est protégée par un mot de passe.

tr: Parola yanlış.
en: The password is wrong.
de: Das Passwort ist falsch.
fr: Le mot de passe est incorrect.

tr: “{}” geçerli bir proje dosyası değil.
en: “{0}” is not a valid project file.
de: „{0}“ ist keine gültige Projektdatei.
fr: « {0} » n'est pas un fichier de projet valide.

tr: “{}” okunamadı: {}
en: “{0}” could not be read: {1}
de: „{0}“ konnte nicht gelesen werden: {1}
fr: « {0} » n'a pas pu être lu : {1}

tr: Pencere kapatılmış.
en: The window was closed.
de: Das Fenster wurde geschlossen.
fr: La fenêtre a été fermée.

tr: Tam Yedek Al
en: Full Backup
de: Vollständiges Backup
fr: Sauvegarde complète

tr: Yedekten Geri Yükle
en: Restore from Backup
de: Aus Backup wiederherstellen
fr: Restaurer une sauvegarde

tr: Geri yüklenecek yedek dosyasını seçin.
en: Choose the backup file to restore.
de: Wählen Sie die Backup-Datei zum Wiederherstellen.
fr: Choisissez le fichier de sauvegarde à restaurer.

tr: ProjeMAC parola, erişim anahtarı ya da Keychain kaydı saklamaz; yeni Mac'te yeniden giriş gerektiren bir alan yoktur. Pencere konumları, son kullanılanlar listesi ve güncelleme geçmişi bu Mac'e özeldir ve aktarılmaz.
en: ProjeMAC stores no passwords, access tokens or Keychain items, so there is nothing to enter again on the new Mac. Window positions, recent items and the update history belong to this Mac and are not transferred.
de: ProjeMAC speichert keine Passwörter, Zugriffstoken oder Schlüsselbundeinträge; auf dem neuen Mac muss nichts erneut eingegeben werden. Fensterpositionen, benutzte Dokumente und der Update-Verlauf gehören zu diesem Mac und werden nicht übertragen.
fr: ProjeMAC n'enregistre ni mot de passe, ni jeton d'accès, ni élément du trousseau ; rien n'est à saisir de nouveau sur le nouveau Mac. La position des fenêtres, les éléments récents et l'historique des mises à jour sont propres à ce Mac et ne sont pas transférés.

tr: Yedek hazır ve denetlendi: {} proje.
en: The backup is ready and verified: {0} {0:project|projects}.
de: Das Backup ist fertig und geprüft: {0} {0:Projekt|Projekte}.
fr: La sauvegarde est prête et vérifiée : {0} {0:projet|projets}.

tr: Bu dosyayı yeni Mac'e kopyalayın ve orada Dosya > Yedekten Geri Yükle'yi seçin.
en: Copy this file to the new Mac and choose File > Restore from Backup there.
de: Kopieren Sie diese Datei auf den neuen Mac und wählen Sie dort Ablage > Aus Backup wiederherstellen.
fr: Copiez ce fichier sur le nouveau Mac, puis choisissez Fichier > Restaurer une sauvegarde.

tr: Finder'da Göster
en: Show in Finder
de: Im Finder zeigen
fr: Afficher dans le Finder

tr: Yedekle…
en: Back Up…
de: Sichern …
fr: Sauvegarder…

tr: Projeler
en: Projects
de: Projekte
fr: Projets

tr: Bu Mac'teki projeler aranıyor…
en: Looking for projects on this Mac…
de: Projekte auf diesem Mac werden gesucht …
fr: Recherche des projets sur ce Mac…

tr: Proje Ekle…
en: Add Project…
de: Projekt hinzufügen …
fr: Ajouter un projet…

tr: Henüz dosyaya kaydedilmedi
en: Not saved to a file yet
de: Noch nicht als Datei gesichert
fr: Pas encore enregistré dans un fichier

tr: Proje bulunamadı.
en: No projects found.
de: Keine Projekte gefunden.
fr: Aucun projet trouvé.

tr: Listede olmayan projeleri, örneğin harici bir diskteyse, “Proje Ekle…” ile ekleyin. Her proje görevleri, kaynakları, takvimi, baseline'ı, ekleri ve logolarıyla birlikte alınır. Firma adı ve logosu, dil ve biçimler, görünüm ve güncelleme tercihi de yedeğe girer.
en: Use “Add Project…” for projects that are not listed, for example on an external disk. Each project is saved with its tasks, resources, calendar, baseline, attachments and logos. The company name and logo, language and formats, appearance and update preference are included too.
de: Fügen Sie Projekte, die nicht aufgeführt sind, etwa auf einem externen Volume, mit „Projekt hinzufügen …“ hinzu. Jedes Projekt wird mit Vorgängen, Ressourcen, Kalender, Basisplan, Anhängen und Logos gesichert. Firmenname und -logo, Sprache und Formate, Erscheinungsbild und Update-Einstellung sind ebenfalls enthalten.
fr: Ajoutez avec « Ajouter un projet… » les projets absents de la liste, par exemple sur un disque externe. Chaque projet est sauvegardé avec ses tâches, ressources, calendrier, planification de référence, pièces jointes et logos. Le nom et le logo de la société, la langue et les formats, l'apparence et la préférence de mise à jour sont aussi inclus.

tr: Yedeği parola ile şifrele
en: Encrypt the backup with a password
de: Backup mit einem Passwort verschlüsseln
fr: Chiffrer la sauvegarde avec un mot de passe

tr: Parola (en az {} karakter)
en: Password (at least {0} characters)
de: Passwort (mindestens {0} Zeichen)
fr: Mot de passe (au moins {0} caractères)

tr: Parolayı yineleyin
en: Repeat the password
de: Passwort wiederholen
fr: Répétez le mot de passe

tr: Parolalar aynı değil.
en: The passwords do not match.
de: Die Passwörter stimmen nicht überein.
fr: Les mots de passe ne correspondent pas.

tr: Parola hiçbir yerde saklanmaz. Unutursanız yedek açılamaz.
en: The password is not stored anywhere. If you forget it, the backup cannot be opened.
de: Das Passwort wird nirgends gespeichert. Ohne das Passwort lässt sich das Backup nicht öffnen.
fr: Le mot de passe n'est enregistré nulle part. Si vous l'oubliez, la sauvegarde ne pourra pas être ouverte.

tr: Projeler hazırlanıyor…
en: Preparing projects…
de: Projekte werden vorbereitet …
fr: Préparation des projets…

tr: Yedek yazılıyor ve denetleniyor…
en: Writing and verifying the backup…
de: Backup wird geschrieben und geprüft …
fr: Écriture et vérification de la sauvegarde…

tr: Parola
en: Password
de: Passwort
fr: Mot de passe

tr: Geri Yükle
en: Restore
de: Wiederherstellen
fr: Restaurer

tr: Yedeğin İçeriği
en: Contents of the Backup
de: Inhalt des Backups
fr: Contenu de la sauvegarde

tr: {} tarihinde ProjeMAC {} (derleme {}) ile alındı. Dosya sağlam.
en: Made on {0} with ProjeMAC {1} (build {2}). The file is intact.
de: Erstellt am {0} mit ProjeMAC {1} (Build {2}). Die Datei ist unversehrt.
fr: Créée le {0} avec ProjeMAC {1} (build {2}). Le fichier est intact.

tr: {} görev
en: {0} {0:task|tasks}
de: {0} {0:Vorgang|Vorgänge}
fr: {0} {0:tâche|tâches}

tr: Yedekte proje yok.
en: The backup contains no projects.
de: Das Backup enthält keine Projekte.
fr: La sauvegarde ne contient aucun projet.

tr: Projelerin Klasörü
en: Folder for the Projects
de: Ordner für die Projekte
fr: Dossier des projets

tr: Ayarları da geri yükle: firma adı ve logosu, dil ve biçimler, görünüm, güncelleme tercihi
en: Also restore the settings: company name and logo, language and formats, appearance, update preference
de: Auch die Einstellungen wiederherstellen: Firmenname und -logo, Sprache und Formate, Erscheinungsbild, Update-Einstellung
fr: Restaurer aussi les réglages : nom et logo de la société, langue et formats, apparence, préférence de mise à jour

tr: Önce bu Mac'teki verilerin güvenlik yedeği alınır. Var olan hiçbir proje dosyası değiştirilmez; aynı adlı farklı bir dosya varsa yeni dosyanın adına numara eklenir. Bir sorun çıkarsa yapılanlar geri alınır.
en: A safety backup of the data on this Mac is made first. No existing project file is changed; if a different file has the same name, a number is added to the new one. If a problem occurs, everything is undone.
de: Zuerst wird ein Sicherheits-Backup der Daten auf diesem Mac erstellt. Vorhandene Projektdateien werden nicht geändert; hat eine andere Datei denselben Namen, erhält die neue eine Nummer. Bei einem Problem wird alles rückgängig gemacht.
fr: Une sauvegarde de sécurité des données de ce Mac est d'abord créée. Aucun fichier de projet existant n'est modifié ; si un autre fichier porte le même nom, un numéro est ajouté au nouveau. En cas de problème, tout est annulé.

tr: Geri yükleme tamamlandı.
en: The restore is complete.
de: Die Wiederherstellung ist abgeschlossen.
fr: La restauration est terminée.

tr: {} proje geri yüklendi.
en: {0} {0:project|projects} restored.
de: {0} {0:Projekt|Projekte} wiederhergestellt.
fr: {0} {0:projet restauré|projets restaurés}.

tr: {} projenin adına numara eklendi, çünkü aynı adlı farklı bir dosya vardı.
en: A number was added to the name of {0} {0:project|projects} because a different file had the same name.
de: Bei {0} {0:Projekt|Projekten} wurde dem Namen eine Nummer hinzugefügt, weil eine andere Datei denselben Namen hatte.
fr: Un numéro a été ajouté au nom de {0} {0:projet|projets}, car un autre fichier portait le même nom.

tr: {} proje klasörde zaten aynı içerikle vardı.
en: {0} {0:project was|projects were} already in the folder with the same content.
de: {0} {0:Projekt war|Projekte waren} bereits mit gleichem Inhalt im Ordner.
fr: {0} {0:projet était|projets étaient} déjà dans le dossier avec le même contenu.

tr: Önceki verilerin güvenlik yedeği:
en: Safety backup of the previous data:
de: Sicherheits-Backup der bisherigen Daten:
fr: Sauvegarde de sécurité des données précédentes :

tr: Yedek denetleniyor…
en: Verifying the backup…
de: Backup wird geprüft …
fr: Vérification de la sauvegarde…

tr: Mevcut veriler yedekleniyor…
en: Backing up the present data…
de: Vorhandene Daten werden gesichert …
fr: Sauvegarde des données actuelles…

tr: Projeler geri yükleniyor…
en: Restoring projects…
de: Projekte werden wiederhergestellt …
fr: Restauration des projets…

tr: Güncelleme güvenilir bir adresten gelmiyor, bu yüzden indirilmedi.
en: The update does not come from a trusted address, so it was not downloaded.
de: Das Update stammt nicht von einer vertrauenswürdigen Adresse und wurde deshalb nicht geladen.
fr: La mise à jour ne provient pas d'une adresse fiable ; elle n'a donc pas été téléchargée.

# Country holidays and regional formats

tr: Tarih anlaşılamadı: {}. Örnek: {}
en: Date not understood: {0}. Example: {1}
de: Datum nicht verstanden: {0}. Beispiel: {1}
fr: Date non comprise : {0}. Exemple : {1}

tr: Tatil verileri okunamadı.
en: The holiday data could not be read.
de: Die Feiertagsdaten konnten nicht gelesen werden.
fr: Impossible de lire les données des jours fériés.

tr: Telafi Çalışma Günü
en: Replacement Working Day
de: Ersatzarbeitstag
fr: Jour de travail de remplacement

tr: Ülke Tatillerini Ekle
en: Add Country Holidays
de: Feiertage eines Landes hinzufügen
fr: Ajouter les jours fériés d'un pays

tr: Ülke Tatillerini Ekle…
en: Add Country Holidays…
de: Feiertage eines Landes hinzufügen …
fr: Ajouter les jours fériés d'un pays…

tr: Ülke Tatilleri
en: Holidays
de: Feiertage
fr: Jours fériés

tr: Seçtiğiniz ülkenin resmi ve dini tatillerini takvime ekler
en: Adds the public and religious holidays of the country you choose to the calendar
de: Trägt die gesetzlichen und religiösen Feiertage des gewählten Landes in den Kalender ein
fr: Ajoute au calendrier les jours fériés et fêtes religieuses du pays choisi

tr: Bir ülkenin tatillerini ekleyin ya da kendi gününüzü girin.
en: Add the holidays of a country or enter your own days.
de: Fügen Sie die Feiertage eines Landes hinzu oder geben Sie eigene Tage ein.
fr: Ajoutez les jours fériés d'un pays ou saisissez vos propres jours.

tr: Yarım günlerde belirtilen saate kadar çalışılır. Resmi kararlarla sonradan değişen tatilleri kendiniz düzenleyin.
en: On half days people work until the time shown. Edit holidays yourself when an official decision changes them later.
de: An halben Tagen wird bis zur angegebenen Uhrzeit gearbeitet. Ändern Sie Feiertage selbst, wenn sie später amtlich verlegt werden.
fr: Les demi-journées sont travaillées jusqu'à l'heure indiquée. Modifiez vous-même les jours fériés changés plus tard par une décision officielle.

tr: {} kayıt eklendi.
en: {0} {0:entry|entries} added.
de: {0} {0:Eintrag|Einträge} hinzugefügt.
fr: {0} {0:entrée ajoutée|entrées ajoutées}.

tr: Ülke Ara
en: Search Countries
de: Land suchen
fr: Rechercher un pays

tr: Ülke bulunamadı.
en: No country found.
de: Kein Land gefunden.
fr: Aucun pays trouvé.

tr: Veri tarihi: {}
en: Data of {0}
de: Datenstand: {0}
fr: Données du {0}

tr: Verileri Güncelle
en: Update Data
de: Daten aktualisieren
fr: Actualiser les données

tr: Yeni tatil verisi olup olmadığına internetten bakar. Seçtiğiniz ülke gönderilmez.
en: Looks for newer holiday data on the internet. The country you choose is not sent.
de: Sucht im Internet nach neueren Feiertagsdaten. Das gewählte Land wird nicht übertragen.
fr: Recherche sur Internet des données plus récentes. Le pays choisi n'est pas transmis.

tr: Hiçbirini Seçme
en: Select None
de: Keine auswählen
fr: Ne rien sélectionner

tr: Uygula
en: Apply
de: Anwenden
fr: Appliquer

tr: {} Tatili Ekle
en: Add {0} {0:Holiday|Holidays}
de: {0} {0:Feiertag|Feiertage} hinzufügen
fr: Ajouter {0} {0:jour férié|jours fériés}

tr: Tatil verileri güncellendi.
en: The holiday data was updated.
de: Die Feiertagsdaten wurden aktualisiert.
fr: Les données des jours fériés ont été actualisées.

tr: Tatil verileri zaten güncel.
en: The holiday data is up to date.
de: Die Feiertagsdaten sind aktuell.
fr: Les données des jours fériés sont à jour.

tr: Güncellenemedi; kayıtlı veriler kullanılıyor. {}
en: The update failed; the stored data is used. {0}
de: Aktualisierung fehlgeschlagen; die gespeicherten Daten werden verwendet. {0}
fr: Échec de l'actualisation ; les données enregistrées sont utilisées. {0}

tr: İlk Yıl
en: First Year
de: Erstes Jahr
fr: Première année

tr: Son Yıl
en: Last Year
de: Letztes Jahr
fr: Dernière année

tr: Takvimde var
en: Already in the calendar
de: Bereits im Kalender
fr: Déjà dans le calendrier

tr: Ukrayna'da sıkıyönetim süresince resmi tatiller iş günü sayılıyor; bu yüzden eklenecek tatil yok. İş yeriniz tatil yapıyorsa o günleri çalışma takvimine kendiniz ekleyin.
en: Under martial law, public holidays in Ukraine are working days, so there is nothing to add. If your company takes them off, add those days to the working calendar yourself.
de: Während des Kriegsrechts sind Feiertage in der Ukraine Arbeitstage, daher gibt es nichts hinzuzufügen. Wenn Ihr Betrieb an diesen Tagen schließt, tragen Sie sie selbst im Arbeitskalender ein.
fr: Sous la loi martiale, les jours fériés sont des jours ouvrés en Ukraine : il n'y a donc rien à ajouter. Si votre entreprise les chôme, ajoutez-les vous-même au calendrier de travail.

tr: Dosya okunuyor…
en: Reading the file…
de: Datei wird gelesen…
fr: Lecture du fichier…

tr: Bu ülke için tatil verisi yok. Tatilleri çalışma takvimine kendiniz ekleyin.
en: There is no holiday data for this country. Add the holidays to the working calendar yourself.
de: Für dieses Land gibt es keine Feiertagsdaten. Tragen Sie die Feiertage selbst im Arbeitskalender ein.
fr: Il n'y a pas de données de jours fériés pour ce pays. Ajoutez-les vous-même au calendrier de travail.

tr: Bu yıllar için tatil bulunamadı.
en: No holidays found for these years.
de: Für diese Jahre wurden keine Feiertage gefunden.
fr: Aucun jour férié trouvé pour ces années.

tr: Tarihi kesinleşmemiş tatiller listede yok: {}. Resmi duyurudan sonra kendiniz ekleyin.
en: Holidays without a confirmed date are not listed: {0}. Add them yourself after the official announcement.
de: Feiertage ohne bestätigtes Datum sind nicht aufgeführt: {0}. Fügen Sie sie nach der amtlichen Bekanntgabe selbst hinzu.
fr: Les jours fériés dont la date n'est pas confirmée ne figurent pas dans la liste : {0}. Ajoutez-les après l'annonce officielle.

tr: Yalnızca ülke genelindeki tatiller gösterilir; eyalet ve bölge tatillerini kendiniz ekleyin. Kaynak: açık kaynaklı “holidays” verisi (MIT).
en: Only nationwide holidays are shown; add those of states and regions yourself. Source: the open-source “holidays” data (MIT).
de: Nur landesweite Feiertage werden angezeigt; fügen Sie regionale selbst hinzu. Quelle: die Open-Source-Daten „holidays“ (MIT).
fr: Seuls les jours fériés nationaux sont affichés ; ajoutez vous-même ceux des régions. Source : données open source « holidays » (MIT).

tr: Projenin biçimlerini ve hafta sonunu da bu ülkeye göre ayarla
en: Also use the formats and weekend of this country for the project
de: Auch Formate und Wochenende dieses Landes für das Projekt übernehmen
fr: Appliquer aussi au projet les formats et le week-end de ce pays

tr: Hafta sonu: {}
en: Weekend: {0}
de: Wochenende: {0}
fr: Week-end : {0}

tr: Ülke
en: Country
de: Land
fr: Pays

tr: Uygulama diline göre
en: As the app's language
de: Wie die Sprache der App
fr: Selon la langue de l'app

tr: Tarih Biçimi
en: Date Format
de: Datumsformat
fr: Format de date

tr: Saat Biçimi
en: Time Format
de: Uhrzeitformat
fr: Format de l'heure

tr: Ondalık Ayracı
en: Decimal Separator
de: Dezimaltrennzeichen
fr: Séparateur décimal

tr: Binlik Ayracı
en: Thousands Separator
de: Tausendertrennzeichen
fr: Séparateur de milliers

tr: Haftanın İlk Günü
en: First Day of the Week
de: Erster Tag der Woche
fr: Premier jour de la semaine

tr: Otomatik ({})
en: Automatic ({0})
de: Automatisch ({0})
fr: Automatique ({0})

tr: Çalışma takviminin hafta sonunu da değiştir; görevler yeniden planlanır
en: Also change the weekend of the working calendar; tasks are rescheduled
de: Auch das Wochenende des Arbeitskalenders ändern; Vorgänge werden neu geplant
fr: Modifier aussi le week-end du calendrier de travail ; les tâches sont replanifiées

tr: Bölgesel Biçimler
en: Regional Formats
de: Regionale Formate
fr: Formats régionaux

tr: Bu projenin ekranlarında ve çıktılarında kullanılır; uygulama dilini değiştirmez. Kendi seçtiğiniz biçimler ülke değişince korunur.
en: Used on the screens and in the exports of this project; the app's language does not change. Formats you have chosen yourself stay when the country changes.
de: Gilt für Ansichten und Ausgaben dieses Projekts; die Sprache der App ändert sich nicht. Selbst gewählte Formate bleiben erhalten, wenn sich das Land ändert.
fr: Utilisés dans les écrans et les exports de ce projet ; la langue de l'app ne change pas. Les formats que vous avez choisis sont conservés si le pays change.

# Publisher of updates

tr: Güncellemenin ProjeMAC'in yayıncısından geldiği doğrulanamadı, bu yüzden kurulmadı.
en: The update could not be verified as coming from the publisher of ProjeMAC, so it was not installed.
de: Es konnte nicht bestätigt werden, dass das Update vom Herausgeber von ProjeMAC stammt. Es wurde deshalb nicht installiert.
fr: Impossible de vérifier que la mise à jour provient de l'éditeur de ProjeMAC ; elle n'a donc pas été installée.

# Checked project files

tr: Bu proje dosyası açılamıyor: içinde beklenmeyen içerik ya da geçersiz değerler var.
en: This project file cannot be opened: it has unexpected content or invalid values.
de: Diese Projektdatei kann nicht geöffnet werden: Sie enthält unerwartete Inhalte oder ungültige Werte.
fr: Ce fichier de projet ne peut pas être ouvert : il contient des éléments inattendus ou des valeurs non valides.

# Protection of backups

tr: Şifrelenmemiş yedeği eline geçiren herkes bütün projelerinizi okuyabilir.
en: Anyone who gets hold of an unencrypted backup can read all your projects.
de: Wer ein unverschlüsseltes Backup in die Hände bekommt, kann alle Ihre Projekte lesen.
fr: Toute personne qui met la main sur une sauvegarde non chiffrée peut lire tous vos projets.

tr: Bu yedekte otomatik güncelleme denetimi kapalı; ayarlar geri yüklenince bu Mac'te de kapanır.
en: Automatic update checks are off in this backup; restoring the settings turns them off on this Mac too.
de: In diesem Backup ist die automatische Updateprüfung ausgeschaltet; mit den Einstellungen wird sie auch auf diesem Mac ausgeschaltet.
fr: La recherche automatique de mises à jour est désactivée dans cette sauvegarde ; la restauration des réglages la désactivera aussi sur ce Mac.

tr: Güvenlik yedeği şifrelenmez; yalnızca bu Mac'teki hesabınız okuyabilir.
en: The safety copy is not encrypted; only your account on this Mac can read it.
de: Die Sicherheitskopie wird nicht verschlüsselt; nur Ihr Benutzerkonto auf diesem Mac kann sie lesen.
fr: La copie de sécurité n'est pas chiffrée ; seul votre compte sur ce Mac peut la lire.

tr: Güvenlik yedeği, bu yedeğin parolasıyla şifrelenir.
en: The safety copy is encrypted with the password of this backup.
de: Die Sicherheitskopie wird mit dem Passwort dieses Backups verschlüsselt.
fr: La copie de sécurité est chiffrée avec le mot de passe de cette sauvegarde.

# Navigation

tr: Açık ekran: {}
en: Open screen: {0}
de: Geöffnete Ansicht: {0}
fr: Écran ouvert : {0}
"""#
}
