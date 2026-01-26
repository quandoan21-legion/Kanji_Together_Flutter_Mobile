import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MomentumTheme {
  static const Color primaryColor = Color(0xFF007BFF);
  static const Color accentColor = Color(0xFFFD7E14);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color textColor = Color(0xFF212529);

  static ThemeData get themeData {
    return ThemeData(
      primaryColor: primaryColor,
      colorScheme: ColorScheme.fromSwatch().copyWith(
        secondary: accentColor,
        background: backgroundColor,
      ),
      scaffoldBackgroundColor: backgroundColor,
      textTheme: GoogleFonts.latoTextTheme(
        TextTheme(
          displayLarge: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          displayMedium: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          displaySmall: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          headlineMedium: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          headlineSmall: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          titleLarge: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          bodyLarge: GoogleFonts.lato(
            color: textColor,
          ),
          bodyMedium: GoogleFonts.lato(
            color: textColor,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: GoogleFonts.montserrat(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      buttonTheme: ButtonThemeData(
        buttonColor: accentColor,
        textTheme: ButtonTextTheme.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentColor,
      ),
    );
  }
}
