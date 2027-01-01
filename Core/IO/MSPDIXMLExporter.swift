import Foundation

public enum MSPDIXMLExporter {
    private static func isoDate(_ epoch: Int64) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f.string(from: Date(timeIntervalSince1970: TimeInterval(epoch)))
    }

    private static func isoDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        return "PT\(h)H\(m)M0S"
    }

    private static func escapeXML(_ text: String) -> String {
        // Invisible control characters, as some programs leave them in copied text, make a file unreadable
        String(String.UnicodeScalarView(text.unicodeScalars.filter {
            $0.value >= 0x20 && $0.value != 0xFFFE && $0.value != 0xFFFF || $0 == "\t" || $0 == "\n" || $0 == "\r"
        }))
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }

    private static func mspdiLinkType(_ type: DependencyType) -> Int {
        switch type {
        case .FF: return 0
        case .FS: return 1
        case .SF: return 2
        case .SS: return 3
        }
    }

    private static func mspdiConstraintType(_ type: ConstraintType) -> Int {
        switch type {
        case .ASAP: return 0
        case .ALAP: return 1
        case .MSO: return 2
        case .MFO: return 3
        case .SNET: return 4
        case .SNLT: return 5
        case .FNET: return 6
        case .FNLT: return 7
        }
    }

    public static func exportXML(
        project: Project,
        tasks: [TaskItem],
        dependencies: [TaskDependency],
        resources: [ResourceItem],
        assignments: [ResourceAssignment],
        calendar: WorkCalendar? = nil,
        calendarExceptions: [CalendarException] = [],
        resourceLeaves: [String: [CalendarException]] = [:],
        includesCosts: Bool = true
    ) -> String {
        let taskUIDMap = Dictionary(uniqueKeysWithValues: tasks.enumerated().map { ($1.id, $0 + 1) })
        let resUIDMap = Dictionary(uniqueKeysWithValues: resources.enumerated().map { ($1.id, $0 + 1) })

        // Only together with the project calendar, which theirs are based on
        let resourceCalendars = calendar == nil ? [] : resources.enumerated().compactMap { index, res in
            resourceLeaves[res.id].flatMap { leaves in
                res.resourceType == .work && !leaves.isEmpty ? (uid: index + 2, name: res.name, leaves: leaves) : nil
            }
        }

        var xml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Project xmlns="http://schemas.microsoft.com/project">
          <Name>\(escapeXML(project.name))</Name>
          <StartDate>\(isoDate(project.startDate))</StartDate>
          <FinishDate>\(isoDate(project.finishDate ?? project.startDate))</FinishDate>
          <CurrencyCode>\(escapeXML(project.currencyCode))</CurrencyCode>\(calendar.map { "\n  <CalendarUID>1</CalendarUID>" + MSPDICalendarWriter.defaultTimes($0) } ?? "")
          <MinutesPerDay>\(project.minutesPerDay)</MinutesPerDay>
          <MinutesPerWeek>\(Int((project.hoursPerWeek * 60).rounded()))</MinutesPerWeek>
          <DaysPerMonth>\(project.daysPerMonth)</DaysPerMonth>\(calendar.map { MSPDICalendarWriter.xml($0, exceptions: calendarExceptions, resources: resourceCalendars, escape: escapeXML) } ?? "")
          <Tasks>
        """

        for (index, task) in tasks.enumerated() {
            let uid = index + 1
            let incoming = dependencies.filter { $0.successorId == task.id }
            xml += """
            
                <Task>
                  <UID>\(uid)</UID>
                  <ID>\(uid)</ID>
                  <Name>\(escapeXML(task.name))</Name>
                  <Manual>\(task.schedulingMode == .manual ? 1 : 0)</Manual>
                  <WBS>\(escapeXML(task.wbsCode))</WBS>
                  <OutlineLevel>\(task.outlineLevel + 1)</OutlineLevel>
                  <Start>\(isoDate(task.startDate))</Start>
                  <Finish>\(isoDate(task.endDate))</Finish>
                  <Duration>\(isoDuration(task.durationMinutes))</Duration>
                  <Milestone>\(task.taskType == .milestone ? 1 : 0)</Milestone>
                  <Summary>\(task.taskType == .summary ? 1 : 0)</Summary>
                  <Critical>\(task.isCritical ? 1 : 0)</Critical>
                  <PercentComplete>\(Int(task.percentComplete.rounded()))</PercentComplete>
                  <ConstraintType>\(mspdiConstraintType(task.constraintType))</ConstraintType>
            """
            if includesCosts {
                xml += "\n      <FixedCost>\(String(format: "%.2f", task.fixedCost))</FixedCost>"
                xml += "\n      <Cost>\(String(format: "%.2f", task.fixedCost + task.calculatedCost))</Cost>"
            }
            if let constraintDate = task.constraintDate {
                xml += "\n      <ConstraintDate>\(isoDate(constraintDate))</ConstraintDate>"
            }
            if let notes = task.notes, !notes.isEmpty {
                xml += "\n      <Notes>\(escapeXML(notes))</Notes>"
            }
            for dep in incoming {
                if let predUID = taskUIDMap[dep.predecessorId] {
                    // MSPDI LinkLag is in tenths of a minute (1 minute = 10)
                    let lagTenths = dep.lagMinutes * 10
                    xml += """
                    
                          <PredecessorLink>
                            <PredecessorUID>\(predUID)</PredecessorUID>
                            <Type>\(mspdiLinkType(dep.type))</Type>
                            <LinkLag>\(lagTenths)</LinkLag>
                          </PredecessorLink>
                    """
                }
            }
            xml += "\n    </Task>"
        }

        xml += "\n  </Tasks>\n  <Resources>"
        for (index, res) in resources.enumerated() {
            let uid = index + 1
            let typeCode = res.resourceType == .work ? 1 : (res.resourceType == .material ? 0 : 2)
            xml += """
            
                <Resource>
                  <UID>\(uid)</UID>
                  <ID>\(uid)</ID>
                  <Name>\(escapeXML(res.name))</Name>
                  <Type>\(typeCode)</Type>
                  <Initials>\(escapeXML(res.initials ?? ""))</Initials>
                  <MaxUnits>\(String(format: "%.4f", res.maxUnits))</MaxUnits>
                  <StandardRate>\(String(format: "%.2f", res.standardRate))</StandardRate>
                  <OvertimeRate>\(String(format: "%.2f", res.overtimeRate))</OvertimeRate>
                  <CostPerUse>\(String(format: "%.2f", res.costPerUse))</CostPerUse>\(resourceCalendars.contains { $0.uid == uid + 1 } ? "\n      <CalendarUID>\(uid + 1)</CalendarUID>" : "")
                </Resource>
            """
        }

        xml += "\n  </Resources>\n  <Assignments>"
        for (index, asg) in assignments.enumerated() {
            guard let tUID = taskUIDMap[asg.taskId], let rUID = resUIDMap[asg.resourceId] else { continue }
            // Only work resources have hours; material and cost assignments are described by their units.
            let work = resources[rUID - 1].resourceType == .work
                ? "\n      <Work>\(isoDuration(asg.workMinutes))</Work>" : ""
            xml += """
            
                <Assignment>
                  <UID>\(index + 1)</UID>
                  <TaskUID>\(tUID)</TaskUID>
                  <ResourceUID>\(rUID)</ResourceUID>
                  <Units>\(String(format: "%.4f", asg.units))</Units>\(work)
                  <Cost>\(String(format: "%.2f", asg.plannedCost))</Cost>
                </Assignment>
            """
        }

        xml += "\n  </Assignments>\n</Project>\n"
        return xml
    }
}
