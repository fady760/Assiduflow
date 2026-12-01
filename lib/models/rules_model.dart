class InstitutionRules {
  double minAttendanceRate;
  int maxAbsences;
  int lateGraceMinutes;
  bool allowSelfDeclaration;

  InstitutionRules({
    this.minAttendanceRate = 75.0,
    this.maxAbsences = 4,
    this.lateGraceMinutes = 15,
    this.allowSelfDeclaration = true,
  });
}
