import 'package:flutter/material.dart';

class MenuPointWidget extends StatelessWidget {
  final Widget nextDestination;
  final String apiType;
  final String name;
  const MenuPointWidget({
    super.key,
    required this.nextDestination,
    required this.apiType,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: .circular(16),
        border: Border.all(color: Colors.white),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.white60, Colors.white10]),

          borderRadius: .circular(16),
        ),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  apiType,
                  style: TextStyle(fontSize: 16, color: Color(0xff748cab)),
                ),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: .w500,
                    color: Color(0xff1d2d44),
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => nextDestination),
                );
              },
              icon: Icon(Icons.arrow_forward),
            ),
          ],
        ),
      ),
    );
  }
}
