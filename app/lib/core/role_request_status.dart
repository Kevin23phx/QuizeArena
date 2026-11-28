/// État d'une demande de passage au statut enseignant.
enum RoleRequestStatus {
  pending,
  approved,
  rejected;

  static RoleRequestStatus parse(String? value) {
    for (final s in RoleRequestStatus.values) {
      if (s.name == value) return s;
    }
    return RoleRequestStatus.pending;
  }
}
