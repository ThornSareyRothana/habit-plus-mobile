import 'package:flutter/material.dart';

const violet = Color(0xff7f77dd),
    ink = Color(0xff403693),
    paper = Color(0xfffafafa),
    mint = Color(0xff416f65);
const line = Color(0xffdfdfdf);
const strong = FontWeight.w600;
const bold = FontWeight.w700;
TextStyle font(
  double size, {
  Color color = Colors.black,
  FontWeight weight = FontWeight.w400,
  bool serif = false,
}) => TextStyle(
  fontSize: size,
  fontFamily: serif ? 'Inria' : 'Inter',
  color: color,
  fontWeight: weight,
  height: 1.2,
  letterSpacing: 0,
);

ThemeData appTheme({required bool green}) => ThemeData(
  fontFamily: 'Inter',
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: green ? mint : violet,
    primary: green ? mint : violet,
  ),
  dividerTheme: const DividerThemeData(space: 1, thickness: 1, color: line),
);
