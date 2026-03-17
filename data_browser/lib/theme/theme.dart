import 'package:data_browser/theme/app_colors.dart';
import 'package:flutter/material.dart';


final ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  scaffoldBackgroundColor: AppColors.lightBackground,
  primaryColor: AppColors.lightAccent,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.lightSecondaryBackground,
    iconTheme: IconThemeData(color: AppColors.lightPrimaryText),
    titleTextStyle: TextStyle(color: AppColors.lightPrimaryText, fontSize: 20),
    elevation: 0,
  ),
  textTheme: TextTheme(
    bodyLarge: TextStyle(color: AppColors.lightPrimaryText),
    bodyMedium: TextStyle(color: AppColors.lightSecondaryText),
  ),
  dividerColor: AppColors.lightBorder,
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: AppColors.lightAccent,
  ),
);

final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.darkBackground,
  primaryColor: AppColors.darkAccent,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.darkSecondaryBackground,
    iconTheme: IconThemeData(color: AppColors.darkPrimaryText),
    titleTextStyle: TextStyle(color: AppColors.darkPrimaryText, fontSize: 20),
    elevation: 0,
  ),
  textTheme: TextTheme(
    bodyLarge: TextStyle(color: AppColors.darkPrimaryText),
    bodyMedium: TextStyle(color: AppColors.darkSecondaryText),
  ),
  dividerColor: AppColors.darkBorder,
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: AppColors.darkAccent,
  ),
);
