enum AdminSection {
  overview('Overview', 'Search overview'),
  users('Users', 'Search username or email'),
  tasks('Tasks', 'Search task title'),
  contracts('Contracts', 'Search task title'),
  disputes('Disputes', 'Search dispute reason'),
  auditLogs('Audit Logs', 'Search action or entity'),
  reports('Reports', 'Search reports');

  const AdminSection(this.title, this.searchHint);

  final String title;
  final String searchHint;
}
