import 'package:material_ui/material_ui.dart';

enum ReportMenuOption { inventory, sales }

class ReportsMenuScreen extends StatelessWidget {
  const ReportsMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Informes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('Informe de inventario'),
              subtitle: const Text(
                'Consulta existencias y productos con stock bajo.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, ReportMenuOption.inventory),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Informe de ventas'),
              subtitle: const Text('Compara ventas por categoría y periodo.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, ReportMenuOption.sales),
            ),
          ),
        ],
      ),
    );
  }
}
