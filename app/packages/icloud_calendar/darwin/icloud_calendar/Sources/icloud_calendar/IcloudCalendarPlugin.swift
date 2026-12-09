import EventKit
import Foundation

#if os(iOS)
import Flutter
import UIKit
#elseif os(macOS)
import Cocoa
import FlutterMacOS
#endif

/// Writes billing events into one iCloud calendar and can delete that calendar.
public class IcloudCalendarPlugin: NSObject, FlutterPlugin {
  private static let channelName = "com.isubscribe/icloud_calendar"
  private static let idDefaultsKey = "isubscribe.icloudCalendarId"
  private static let markerPrefix = "isubscribe:"

  private let store = EKEventStore()

  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
    let messenger = registrar.messenger()
    #elseif os(macOS)
    let messenger = registrar.messenger
    #endif
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    let instance = IcloudCalendarPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "replaceEvents":
      Task { @MainActor in
        result(await self.replaceEvents(args))
      }
    case "readEvents":
      Task { @MainActor in
        result(await self.readEvents(args))
      }
    case "removeCalendar":
      Task { @MainActor in
        result(await self.removeCalendar(args))
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @MainActor
  private func replaceEvents(_ args: [String: Any]) async -> [String: Any] {
    if let code = await ensureFullAccess() {
      return fail(code)
    }
    store.refreshSourcesIfNecessary()

    let title = calendarTitle(args)
    let drafts: [EventDraft]
    do {
      drafts = try parseDrafts(args["events"])
    } catch {
      return fail("failed", error.localizedDescription)
    }
    if drafts.isEmpty {
      return ok()
    }

    do {
      let calendar = try ensureCalendar(title: title)
      try rewrite(drafts, in: calendar)
      return ok()
    } catch let error as CalendarWriteError {
      return fail(error.code, error.message)
    } catch {
      return fail("failed", error.localizedDescription)
    }
  }

  /// Reads events already in the iSubscribe calendar. Does not create or delete anything.
  @MainActor
  private func readEvents(_ args: [String: Any]) async -> [String: Any] {
    if let code = await ensureFullAccess() {
      return fail(code)
    }
    store.refreshSourcesIfNecessary()
    guard let calendar = ownedCalendar(title: calendarTitle(args), adopt: true) else {
      return ["ok": true, "events": []]
    }
    var payload: [[String: Any]] = []
    for event in events(in: calendar) {
      guard let token = marker(in: event.notes),
            let day = dayString(of: event) else {
        continue
      }
      payload.append([
        "token": token,
        "title": event.title ?? "",
        "notes": event.notes ?? "",
        "day": day,
      ])
    }
    return ["ok": true, "events": payload]
  }

  private func dayString(of event: EKEvent) -> String? {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = event.timeZone ?? TimeZone.current
    let parts = calendar.dateComponents([.year, .month, .day], from: event.startDate)
    guard let year = parts.year, let month = parts.month, let day = parts.day else {
      return nil
    }
    return String(format: "%04d-%02d-%02d", year, month, day)
  }

  @MainActor
  private func removeCalendar(_ args: [String: Any]) async -> [String: Any] {
    if let code = await ensureFullAccess() {
      return fail(code)
    }
    store.refreshSourcesIfNecessary()

    guard let calendar = ownedCalendar(title: calendarTitle(args), adopt: true) else {
      UserDefaults.standard.removeObject(forKey: Self.idDefaultsKey)
      return ok()
    }
    do {
      try store.removeCalendar(calendar, commit: true)
      UserDefaults.standard.removeObject(forKey: Self.idDefaultsKey)
      return ok()
    } catch {
      return fail("failed", error.localizedDescription)
    }
  }

  @MainActor
  private func ensureFullAccess() async -> String? {
    if #available(iOS 17.0, macOS 14.0, *) {
      let status = EKEventStore.authorizationStatus(for: .event)
      if status == .fullAccess || status == .authorized {
        return nil
      }
      if status != .notDetermined {
        return "permissionDenied"
      }
      do {
        let granted = try await store.requestFullAccessToEvents()
        return granted ? nil : "permissionDenied"
      } catch {
        return "permissionDenied"
      }
    }

    let status = EKEventStore.authorizationStatus(for: .event)
    if status == .authorized {
      return nil
    }
    if status == .denied || status == .restricted {
      return "permissionDenied"
    }
    do {
      let granted = try await store.requestAccess(to: .event)
      return granted ? nil : "permissionDenied"
    } catch {
      return "permissionDenied"
    }
  }

  @MainActor
  private func ensureCalendar(title: String) throws -> EKCalendar {
    if let existing = ownedCalendar(title: title, adopt: true) {
      if existing.title != title {
        existing.title = title
        try store.saveCalendar(existing, commit: true)
      }
      return existing
    }
    guard let source = icloudSource() else {
      throw CalendarWriteError(code: "noIcloud")
    }
    let calendar = EKCalendar(for: .event, eventStore: store)
    calendar.title = title
    calendar.source = source
    calendar.cgColor = brandColor()
    try store.saveCalendar(calendar, commit: true)
    UserDefaults.standard.set(calendar.calendarIdentifier, forKey: Self.idDefaultsKey)
    return calendar
  }

  @MainActor
  private func rewrite(_ drafts: [EventDraft], in calendar: EKCalendar) throws {
    var prepared: [(EventDraft, Date, Date)] = []
    var seen: Set<String> = []
    for draft in drafts {
      if seen.contains(draft.token) {
        continue
      }
      guard let bounds = dayBounds(draft.day) else {
        throw CalendarWriteError(code: "failed", message: "invalid day \(draft.day)")
      }
      seen.insert(draft.token)
      prepared.append((draft, bounds.start, bounds.end))
    }

    // Drop every event we previously wrote. Updating a stretched all-day event
    // in place leaves the extra days on iCloud.
    for event in events(in: calendar) {
      try store.remove(event, span: .thisEvent, commit: false)
    }

    let zone = TimeZone.current
    var local = Calendar(identifier: .gregorian)
    local.timeZone = zone
    for (draft, start, _) in prepared {
      let event = EKEvent(eventStore: store)
      event.calendar = calendar
      event.title = draft.title
      event.notes = composedNotes(draft)
      event.timeZone = zone
      event.startDate = start
      event.endDate = local.date(byAdding: .day, value: 1, to: start) ?? start
      event.isAllDay = true
      event.availability = .free
      event.url = nil
      for days in draft.alarmDaysBefore where days > 0 {
        guard let alarmDay = local.date(byAdding: .day, value: -days, to: start) else { continue }
        var parts = local.dateComponents([.year, .month, .day], from: alarmDay)
        parts.hour = 9
        parts.minute = 0
        parts.timeZone = zone
        guard let fire = local.date(from: parts) else { continue }
        event.addAlarm(EKAlarm(relativeOffset: fire.timeIntervalSince(start)))
      }
      try store.save(event, span: .thisEvent, commit: false)
    }
    try store.commit()
  }

  /// The calendar this app created, or an iCloud calendar of the same name
  /// whose events all carry our marker.
  @MainActor
  private func ownedCalendar(title: String, adopt: Bool) -> EKCalendar? {
    if let saved = UserDefaults.standard.string(forKey: Self.idDefaultsKey),
       let calendar = store.calendar(withIdentifier: saved) {
      return calendar
    }
    guard adopt, let source = icloudSource() else {
      return nil
    }
    let candidates = store.calendars(for: .event).filter { calendar in
      calendar.source.sourceIdentifier == source.sourceIdentifier && calendar.title == title
    }
    for calendar in candidates {
      let rows = events(in: calendar)
      if rows.isEmpty {
        continue
      }
      if rows.allSatisfy({ marker(in: $0.notes) != nil }) {
        UserDefaults.standard.set(calendar.calendarIdentifier, forKey: Self.idDefaultsKey)
        return calendar
      }
    }
    return nil
  }

  /// EventKit only returns the first four years of a predicate. A wider query
  /// silently drops the upcoming events, so the next sync inserts them again.
  @MainActor
  private func events(in calendar: EKCalendar) -> [EKEvent] {
    let gregorian = Calendar(identifier: .gregorian)
    let now = Date()
    guard let rangeStart = gregorian.date(byAdding: .year, value: -1, to: now),
          let rangeEnd = gregorian.date(byAdding: .year, value: 3, to: now) else {
      return []
    }
    var cursor = rangeStart
    var collected: [EKEvent] = []
    var seen: Set<String> = []
    while cursor < rangeEnd {
      guard let next = gregorian.date(byAdding: .year, value: 1, to: cursor) else { break }
      let chunkEnd = min(next, rangeEnd)
      let predicate = store.predicateForEvents(withStart: cursor, end: chunkEnd, calendars: [calendar])
      for event in store.events(matching: predicate) {
        let identifier = event.eventIdentifier ?? ""
        if identifier.isEmpty || seen.insert(identifier).inserted {
          collected.append(event)
        }
      }
      cursor = chunkEnd
    }
    return collected
  }

  private func icloudSource() -> EKSource? {
    store.sources.first { source in
      source.sourceType == .calDAV &&
        source.title.caseInsensitiveCompare("iCloud") == .orderedSame
    }
  }

  private func marker(in notes: String?) -> String? {
    guard let notes else { return nil }
    let flat = notes.replacingOccurrences(of: "\n", with: "")
      .replacingOccurrences(of: "\r", with: "")
    guard let range = flat.range(of: Self.markerPrefix) else { return nil }
    let rest = flat[range.upperBound...]
    let end = rest.firstIndex(where: { $0.isWhitespace }) ?? rest.endIndex
    let token = String(rest[..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
    return token.isEmpty ? nil : token
  }

  private func composedNotes(_ draft: EventDraft) -> String {
    let marker = Self.markerPrefix + draft.token
    let body = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
    if body.isEmpty { return marker }
    return body + "\n" + marker
  }

  /// One local calendar day. End is the next local midnight, which Calendar shows
  /// as exclusive, so the event occupies only `day`.
  private func dayBounds(_ day: String) -> (start: Date, end: Date)? {
    let parts = day.split(separator: "-")
    guard parts.count == 3,
          let year = Int(parts[0]),
          let month = Int(parts[1]),
          let dayNum = Int(parts[2]) else {
      return nil
    }
    let zone = TimeZone.current
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    var components = DateComponents()
    components.calendar = calendar
    components.timeZone = zone
    components.year = year
    components.month = month
    components.day = dayNum
    components.hour = 0
    components.minute = 0
    components.second = 0
    guard let start = calendar.date(from: components),
          let end = calendar.date(byAdding: .day, value: 1, to: start) else {
      return nil
    }
    let check = calendar.dateComponents([.year, .month, .day], from: start)
    if check.year != year || check.month != month || check.day != dayNum {
      return nil
    }
    return (start, end)
  }

  private func parseDrafts(_ raw: Any?) throws -> [EventDraft] {
    guard let rows = raw as? [Any] else { return [] }
    var drafts: [EventDraft] = []
    for row in rows {
      guard let map = row as? [String: Any] else { continue }
      let token = (map["token"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      let title = (map["title"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      let day = (map["day"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      if token.isEmpty || title.isEmpty || day.isEmpty {
        throw CalendarWriteError(code: "failed", message: "missing event fields")
      }
      drafts.append(
        EventDraft(
          token: token,
          title: title,
          notes: map["notes"] as? String ?? "",
          day: day,
          alarmDaysBefore: intList(map["alarmDaysBefore"])
        )
      )
    }
    return drafts
  }

  private func intList(_ value: Any?) -> [Int] {
    guard let list = value as? [Any] else { return [] }
    return list.compactMap { item in
      if let number = item as? Int { return number }
      if let number = item as? NSNumber { return number.intValue }
      return nil
    }
  }

  private func calendarTitle(_ args: [String: Any]) -> String {
    let raw = (args["calendarTitle"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
    if let raw, !raw.isEmpty { return raw }
    return "iSubscribe"
  }

  private func brandColor() -> CGColor {
    #if os(iOS)
    return UIColor(red: 0, green: 122.0 / 255.0, blue: 1, alpha: 1).cgColor
    #else
    return NSColor(srgbRed: 0, green: 122.0 / 255.0, blue: 1, alpha: 1).cgColor
    #endif
  }

  private func ok() -> [String: Any] { ["ok": true] }

  private func fail(_ code: String, _ message: String? = nil) -> [String: Any] {
    var payload: [String: Any] = ["ok": false, "code": code]
    if let message, !message.isEmpty {
      payload["message"] = message
    }
    return payload
  }
}

private struct EventDraft {
  let token: String
  let title: String
  let notes: String
  let day: String
  let alarmDaysBefore: [Int]
}

private struct CalendarWriteError: Error {
  let code: String
  let message: String?

  init(code: String, message: String? = nil) {
    self.code = code
    self.message = message
  }
}
