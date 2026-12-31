import 'package:flutter/material.dart';

class AppBarPadrao extends StatelessWidget implements PreferredSizeWidget {
  final String? titulo;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool centerTitle;
  final bool mostrarMenu;
  final double altura;

  const AppBarPadrao({
    super.key,
    this.titulo,
    this.titleWidget,
    this.actions,
    this.centerTitle = true,
    this.mostrarMenu = false,
    this.altura = 105,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: altura,
      iconTheme: const IconThemeData(color: Colors.white),
      elevation: 0,
      centerTitle: centerTitle,
      backgroundColor: Colors.transparent,

      titleTextStyle: const TextStyle(
        fontWeight: FontWeight.w300,
        color: Colors.white,
        fontSize: 28,
      ),

      leading: mostrarMenu
          ? Padding(
              padding: const EdgeInsets.only(left: 16),
              child: IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              ),
            )
          : null,

      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6A5AE0), Color.fromARGB(255, 164, 82, 186)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),

      title:
          titleWidget ??
          Text(
            titulo ?? '',
            style: const TextStyle(
              fontWeight: FontWeight.w300,
              color: Colors.white,
            ),
          ),

      actions: actions
          ?.map(
            (w) => Padding(padding: const EdgeInsets.only(right: 16), child: w),
          )
          .toList(),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(altura);
}
