class DummyData {
  static const List inventoryItems = [
    {
      'name': 'Cane Sugar',
      'category': 'Raw Ingredients',
      'quantity': 7,
      'minStock': 8,
      'unit': 'kg',
      'expiryStatus': 'Fresh',
      'daysLeft': 30,
    },
    {
      'name': 'Honey',
      'category': 'Raw Ingredients',
      'quantity': 12,
      'minStock': 6,
      'unit': 'kg',
      'expiryStatus': 'Fresh',
      'daysLeft': 60,
    },
    {
      'name': 'Strawberry',
      'category': 'Raw Ingredients',
      'quantity': 11,
      'minStock': 10,
      'unit': 'kg',
      'expiryStatus': 'Expiring Soon',
      'daysLeft': 2,
    },
    {
      'name': 'Whole Milk',
      'category': 'Raw Ingredients',
      'quantity': 12,
      'minStock': 10,
      'unit': 'L',
      'expiryStatus': 'Expiring Soon',
      'daysLeft': 3,
    },
  ];

  static const List crewAccounts = [
    {
      'initial': 'C',
      'name': 'Cashier',
      'email': 'cashier@gmail.com',
      'status': 'Active crew',
    },
    {
      'initial': 'K',
      'name': 'Kitchen Crew',
      'email': 'crew@gmail.com',
      'status': 'Active crew',
    },
  ];

  static const List recentLogs = [
    {
      'title': 'Batch #1043 updated',
      'subtitle': 'Cooling started · 8 min ago',
      'isGreen': true,
    },
    {
      'title': 'Borsa Food receipt scanned',
      'subtitle': '24 items received · 32 min ago',
      'isGreen': false,
    },
  ];

  static const List expenses = [
    {
      'supplier': 'Borsa Food',
      'date': '16 Jun 2026',
      'items': 'Invoice #BF-10482 (24 items)',
      'total': 428.60,
    },
  ];
}
