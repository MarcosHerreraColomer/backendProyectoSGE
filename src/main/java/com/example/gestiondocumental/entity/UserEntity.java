package com.example.gestiondocumental.entity;

import jakarta.persistence.*;
import lombok.Data;

@Entity
@Table(name = "users")
@Data
public class UserEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String username;
    private String password;  // Hashed
    private String email;
    @ManyToOne
    @JoinColumn(name = "role_id")
    private RoleEntity role;
}