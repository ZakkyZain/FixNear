import 'package:flutter/material.dart';

class CategoryItem {
  const CategoryItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class ServiceItem {
  const ServiceItem(this.name, this.meta, this.price);
  final String name;
  final String meta;
  final String price;
}

class Technician {
  const Technician({
    required this.id,
    required this.name,
    required this.skill,
    required this.rating,
    required this.distance,
    required this.price,
  });

  final String id;
  final String name;
  final String skill;
  final String rating;
  final String distance;
  final String price;
}

const categories = <CategoryItem>[
  CategoryItem('Servis AC', Icons.ac_unit_rounded),
  CategoryItem('Listrik', Icons.bolt_rounded),
  CategoryItem('Saluran Air', Icons.plumbing_rounded),
  CategoryItem('Elektronik', Icons.tv_rounded),
  CategoryItem('Furnitur', Icons.chair_rounded),
  CategoryItem('Atap & Bangunan', Icons.roofing_rounded),
  CategoryItem('Cat & Tembok', Icons.format_paint_rounded),
  CategoryItem('Lainnya', Icons.grid_view_rounded),
];

const popularServices = <ServiceItem>[
  ServiceItem('Cuci AC Split', '45–60 menit · Garansi 14 hari', 'Rp 65.000'),
  ServiceItem('Perbaikan Korslet & Stopkontak', '60 menit · Garansi 30 hari', 'Rp 75.000'),
  ServiceItem('Perbaikan Kran & Bocor Pipa', '45–75 menit · Garansi 14 hari', 'Rp 60.000'),
];

const technicians = <Technician>[
  Technician(
    id: 'tech-1',
    name: 'Budi S.',
    skill: 'Servis AC',
    rating: '4.9',
    distance: '1,2 km',
    price: 'Mulai Rp 65.000',
  ),
  Technician(
    id: 'tech-2',
    name: 'Andi W.',
    skill: 'Listrik',
    rating: '4.8',
    distance: '1,8 km',
    price: 'Mulai Rp 75.000',
  ),
  Technician(
    id: 'tech-3',
    name: 'Rudi H.',
    skill: 'Saluran Air',
    rating: '4.9',
    distance: '2,1 km',
    price: 'Mulai Rp 60.000',
  ),
];
