import 'package:flutter/material.dart';
import 'package:frontend_stage/features/configuration/a_device_page.dart';
import 'package:frontend_stage/features/configuration/b_room_page.dart';
import 'package:frontend_stage/features/configuration/c_typeMesure_page.dart';
import 'package:frontend_stage/features/configuration/d_governorate.dart';
import 'package:frontend_stage/features/configuration/e_city_page.dart';

class ConfigurationPage extends StatefulWidget {
  const ConfigurationPage({super.key});

  @override
  State<ConfigurationPage> createState() => _ConfigurationPageState();
}

class _ConfigurationPageState extends State<ConfigurationPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DevicePage()),
              );
            },
            child: ListTile(title: Text('Device')),
          ),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => RoomPage()),
              );
            },
            child: ListTile(title: Text('Room')),
          ),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TypeMesurePage()),
              );
            },
            child: ListTile(title: Text('Type Messure')),
          ),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => GovernoratePage()),
              );
            },
            child: ListTile(title: Text('Governorate')),
          ),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => CityPage()),
              );
            },
            child: ListTile(title: Text('City')),
          ),
        ],
      ),
    );
  }
}
