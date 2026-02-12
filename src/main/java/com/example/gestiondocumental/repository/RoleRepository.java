package com.example.gestiondocumental.repository;

import com.example.gestiondocumental.entity.RoleEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RoleRepository extends JpaRepository<RoleEntity, Long> {
    RoleEntity findByName(RoleEntity.RoleName name);
}