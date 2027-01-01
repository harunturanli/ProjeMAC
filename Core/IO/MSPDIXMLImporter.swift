import Foundation

public struct ImportedProjectBundle: Sendable {
    public let project: Project
    public let tasks: [TaskItem]
    public let dependencies: [TaskDependency]
    public let resources: [ResourceItem]
    public let assignments: [ResourceAssignment]
    /// Nil when the file contains no calendar
    public var calendar: ImportedCalendar?
    /// Days off by resource; `calendarId` is empty
    public var resourceLeaves: [String: [CalendarException]] = [:]
    /// Entries in calendars of resources that have no counterpart here
    public var skippedLeaveCount = 0
}

public enum MSPDIXMLImporter {
    public static func importXML(data: Data) throws -> ImportedProjectBundle {
        let delegate = ParserDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        let isReadable = parser.parse()
        guard delegate.isProjectFile != false else { throw UserError(L("Bu dosya bir MS Project XML dosyası değil.")) }
        guard isReadable else { throw UserError(L("Dosya bozuk ya da XML değil."), detail: "line \(parser.lineNumber)") }
        return delegate.buildBundle()
    }

    private final class ParserDelegate: NSObject, XMLParserDelegate {
        /// Nil until the first element has been read
        private(set) var isProjectFile: Bool?
        private var stack: [String] = []
        private var textBuffer = ""

        private var projectName = L("İçe Aktarılan Proje")
        private var projectStart: Int64 = Int64(Date().timeIntervalSince1970)
        private var currencyCode = "TRY"
        private var hoursPerDay = 8.0
        private var hoursPerWeek = 40.0
        private var calendarUID: Int?
        private var calendars = MSPDICalendarReader()

        private struct RawLink { var predUID = 0; var type = 1; var lagTenths = 0 }
        private struct RawTask {
            var uid = 0; var name = ""; var wbs = "1"; var outlineLevel = 1
            var start: Int64 = 0; var finish: Int64 = 0; var durationMin = 480
            var milestone = false; var summary = false; var isBlankRow = false; var percent: Double = 0
            var constraintType = 0; var constraintDate: Int64?; var manual = false; var fixedCost: Double = 0; var notes: String?
            var links: [RawLink] = []
        }
        private struct RawResource {
            var uid = 0; var name = ""; var type = 1; var initials: String?
            var maxUnits: Double = 1.0; var stdRate: Double = 0; var otRate: Double = 0; var costPerUse: Double = 0
            var calendarUID: Int?
        }
        private struct RawAssignment {
            var taskUID = 0; var resourceUID = 0; var units: Double = 1.0; var workMin = 0; var cost: Double = 0
        }

        private var tasks: [RawTask] = []
        private var resources: [RawResource] = []
        private var assignments: [RawAssignment] = []

        private var curTask: RawTask?
        private var curLink: RawLink?
        private var curRes: RawResource?
        private var curAsg: RawAssignment?

        private let isoFmt: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
            f.timeZone = TimeZone(secondsFromGMT: 0)
            return f
        }()

        private func parseDate(_ str: String) -> Int64? {
            if let d = isoFmt.date(from: str) { return Int64(d.timeIntervalSince1970) }
            let trimmed = String(str.prefix(19))
            if let d = isoFmt.date(from: trimmed) { return Int64(d.timeIntervalSince1970) }
            return nil
        }

        /// "nan" and "inf" are numbers to Swift, but not to a project.
        private func number(_ text: String) -> Double? { Double(text).flatMap { $0.isFinite ? $0 : nil } }

        private func units(_ text: String) -> Double? { number(text).map { min(max($0, 0), 1_000_000_000) } }

        /// Hours in `minutes`, for a day or a week of at most `limit` minutes.
        private func hours(_ text: String, limit: Int) -> Double? {
            Int(text).flatMap { (60...limit).contains($0) ? Double($0) / 60 : nil }
        }

        private func parseISODuration(_ str: String) -> Int {
            // e.g. PT8H30M0S
            let pattern = #"PT(?:(\d+)H)?(?:(\d+)M)?"#
            guard let re = try? NSRegularExpression(pattern: pattern),
                  let m = re.firstMatch(in: str, range: NSRange(str.startIndex..., in: str)) else {
                return 480
            }
            func number(_ group: Int) -> Double { Range(m.range(at: group), in: str).flatMap { Double(str[$0]) } ?? 0 }
            return Int(min(number(1) * 60 + number(2), Double(DurationAndPredecessorParser.maxMinutes)))
        }

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
            if isProjectFile == nil { isProjectFile = elementName == "Project" }
            calendars.start(elementName, parent: stack.last)
            stack.append(elementName)
            textBuffer = ""
            switch elementName {
            case "Task" where stack.dropLast().last == "Tasks":
                curTask = RawTask()
            case "PredecessorLink" where curTask != nil:
                curLink = RawLink()
            case "Resource" where stack.dropLast().last == "Resources":
                curRes = RawResource()
            case "Assignment" where stack.dropLast().last == "Assignments":
                curAsg = RawAssignment()
            default:
                break
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            textBuffer += string
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
            let val = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
            let parent = stack.dropLast().last ?? ""

            if calendars.isReading {
                calendars.end(elementName, parent: parent, value: val, date: parseDate)
                stack.removeLast()
                textBuffer = ""
                return
            }

            // Baseline, TimephasedData, Rate etc. repeat names such as UID, Start or Duration, so only
            // direct children of the current record (or its own closing tag) may set its fields.
            let record = curLink != nil ? "PredecessorLink" : curTask != nil ? "Task" : curRes != nil ? "Resource" : curAsg != nil ? "Assignment" : nil
            if let record, parent != record, elementName != record {
                // Nested detail that is not imported
            } else if curLink != nil {
                switch elementName {
                case "PredecessorUID": curLink?.predUID = Int(val) ?? 0
                case "Type": curLink?.type = Int(val) ?? 1
                case "LinkLag": curLink?.lagTenths = Int(val) ?? 0
                case "PredecessorLink":
                    if let l = curLink { curTask?.links.append(l) }
                    curLink = nil
                default: break
                }
            } else if curTask != nil {
                switch elementName {
                case "UID": curTask?.uid = Int(val) ?? 0
                case "Name": curTask?.name = val
                case L("WBS"): curTask?.wbs = val
                case "OutlineLevel": curTask?.outlineLevel = Int(val) ?? 1
                case "Start": curTask?.start = parseDate(val) ?? projectStart
                case "Finish": curTask?.finish = parseDate(val) ?? projectStart
                case "Duration": curTask?.durationMin = parseISODuration(val)
                case "Milestone": curTask?.milestone = (val == "1")
                case "IsNull": curTask?.isBlankRow = (val == "1")
                case "Summary": curTask?.summary = (val == "1")
                case "PercentComplete": curTask?.percent = min(100, max(0, number(val) ?? 0))
                case "ConstraintType": curTask?.constraintType = Int(val) ?? 0
                case "ConstraintDate": curTask?.constraintDate = parseDate(val)
                case "Manual": curTask?.manual = (val == "1")
                case "FixedCost": curTask?.fixedCost = number(val) ?? 0
                case "Notes": curTask?.notes = val
                case "Task":
                    if var t = curTask, t.uid > 0, !t.isBlankRow {
                        if t.name.isEmpty { t.name = L("Adsız görev") }
                        tasks.append(t)
                    }
                    curTask = nil
                default: break
                }
            } else if curRes != nil {
                switch elementName {
                case "UID": curRes?.uid = Int(val) ?? 0
                case "Name": curRes?.name = val
                case "Type": curRes?.type = Int(val) ?? 1
                case "Initials": curRes?.initials = val.isEmpty ? nil : val
                case "MaxUnits": curRes?.maxUnits = units(val) ?? 1.0
                case "StandardRate": curRes?.stdRate = number(val) ?? 0
                case "OvertimeRate": curRes?.otRate = number(val) ?? 0
                case "CostPerUse": curRes?.costPerUse = number(val) ?? 0
                case "CalendarUID": curRes?.calendarUID = Int(val)
                case "Resource":
                    if let r = curRes, r.uid > 0, !r.name.isEmpty { resources.append(r) }
                    curRes = nil
                default: break
                }
            } else if curAsg != nil {
                switch elementName {
                case "TaskUID": curAsg?.taskUID = Int(val) ?? 0
                case "ResourceUID": curAsg?.resourceUID = Int(val) ?? 0
                case "Units": curAsg?.units = units(val) ?? 1.0
                case "Work": curAsg?.workMin = parseISODuration(val)
                case "Cost": curAsg?.cost = number(val) ?? 0
                case "Assignment":
                    if let a = curAsg, a.taskUID > 0, a.resourceUID > 0 { assignments.append(a) }
                    curAsg = nil
                default: break
                }
            } else if parent == "Project" {
                switch elementName {
                case "Name": if !val.isEmpty { projectName = val }
                case "StartDate": projectStart = parseDate(val) ?? projectStart
                case "CurrencyCode": if !val.isEmpty { currencyCode = val }
                case "CalendarUID": calendarUID = Int(val)
                case "MinutesPerWeek": hoursPerWeek = hours(val, limit: 7 * 1440) ?? hoursPerWeek
                case "MinutesPerDay": hoursPerDay = hours(val, limit: 1440) ?? hoursPerDay
                default: break
                }
            }

            if !stack.isEmpty { stack.removeLast() }
            textBuffer = ""
        }

        func buildBundle() -> ImportedProjectBundle {
            let projectId = UUID().uuidString
            let calId = UUID().uuidString
            let project = Project(
                id: projectId,
                name: projectName,
                startDate: projectStart,
                defaultCalendarId: calId,
                currencyCode: currencyCode,
                hoursPerDay: hoursPerDay,
                hoursPerWeek: hoursPerWeek
            )

            var uidToTaskId: [Int: String] = [:]
            var domainTasks: [TaskItem] = []
            var parentStack: [(level: Int, id: String)] = []

            for (i, rt) in tasks.enumerated() {
                let tid = UUID().uuidString
                uidToTaskId[rt.uid] = tid
                let level = min(max(1, rt.outlineLevel), ImportLimits.maxOutlineLevel + 1) - 1
                while let last = parentStack.last, last.level >= level {
                    parentStack.removeLast()
                }
                let parentId = parentStack.last?.id
                let tType: TaskType = rt.summary ? .summary : (rt.milestone ? .milestone : .task)
                let cType = ConstraintType.allCases.indices.contains(rt.constraintType) ? ConstraintType.allCases[rt.constraintType] : .ASAP

                domainTasks.append(
                    TaskItem(
                        id: tid,
                        projectId: projectId,
                        parentId: parentId,
                        outlineLevel: level,
                        wbsCode: rt.wbs,
                        sortOrder: i,
                        name: rt.name,
                        notes: rt.notes,
                        taskType: tType,
                        schedulingMode: rt.manual ? .manual : .auto,
                        durationMinutes: rt.milestone ? 0 : rt.durationMin,
                        startDate: rt.start == 0 ? projectStart : rt.start,
                        endDate: rt.finish == 0 ? projectStart : rt.finish,
                        constraintType: cType,
                        constraintDate: rt.constraintDate,
                        percentComplete: rt.percent,
                        fixedCost: rt.fixedCost
                    )
                )
                parentStack.append((level, tid))
            }

            var domainDeps: [TaskDependency] = []
            for rt in tasks {
                guard let succId = uidToTaskId[rt.uid] else { continue }
                for link in rt.links {
                    guard let predId = uidToTaskId[link.predUID] else { continue }
                    let dType: DependencyType = switch link.type {
                    case 0: .FF
                    case 2: .SF
                    case 3: .SS
                    default: .FS
                    }
                    domainDeps.append(
                        TaskDependency(
                            projectId: projectId,
                            predecessorId: predId,
                            successorId: succId,
                            type: dType,
                            lagMinutes: max(-DurationAndPredecessorParser.maxMinutes, min(link.lagTenths / 10, DurationAndPredecessorParser.maxMinutes))
                        )
                    )
                }
            }

            var uidToResId: [Int: String] = [:]
            var domainResources: [ResourceItem] = []
            var leaves: [String: [CalendarException]] = [:]
            var skippedLeaves = 0
            for rr in resources {
                let rid = UUID().uuidString
                uidToResId[rr.uid] = rid
                let rType: ResourceType = rr.type == 0 ? .material : (rr.type == 2 ? .cost : .work)
                if rType == .work, let uid = rr.calendarUID {
                    let found = calendars.leaves(uid: uid, projectUID: calendarUID)
                    if !found.leaves.isEmpty { leaves[rid] = found.leaves }
                    skippedLeaves += found.skippedCount
                }
                domainResources.append(
                    ResourceItem(
                        id: rid,
                        projectId: projectId,
                        name: rr.name,
                        initials: rr.initials,
                        resourceType: rType,
                        maxUnits: rr.maxUnits,
                        standardRate: rr.stdRate,
                        overtimeRate: rr.otRate,
                        costPerUse: rr.costPerUse
                    )
                )
            }

            var domainAsgs: [ResourceAssignment] = []
            for ra in assignments {
                guard let tid = uidToTaskId[ra.taskUID], let rid = uidToResId[ra.resourceUID] else { continue }
                domainAsgs.append(
                    ResourceAssignment(
                        taskId: tid,
                        resourceId: rid,
                        units: ra.units,
                        workMinutes: ra.workMin,
                        plannedCost: ra.cost
                    )
                )
            }

            return ImportedProjectBundle(
                project: project,
                tasks: domainTasks,
                dependencies: domainDeps,
                resources: domainResources,
                assignments: domainAsgs,
                calendar: calendars.calendar(uid: calendarUID),
                resourceLeaves: leaves,
                skippedLeaveCount: skippedLeaves
            )
        }
    }
}
