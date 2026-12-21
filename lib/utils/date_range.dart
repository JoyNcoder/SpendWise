typedef DateRange = ({DateTime start, DateTime end});

/// [start] inclusive, [end] exclusive. Plain local midnight for now.
DateRange monthRange(DateTime d) =>
    (start: DateTime(d.year, d.month), end: DateTime(d.year, d.month + 1));

DateRange yearRange(int year) =>
    (start: DateTime(year), end: DateTime(year + 1));