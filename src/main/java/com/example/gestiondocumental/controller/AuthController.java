package com.example.gestiondocumental.controller;

import com.example.gestiondocumental.dto.LoginRequest;
import com.example.gestiondocumental.entity.RoleEntity;
import com.example.gestiondocumental.entity.UserEntity;
import com.example.gestiondocumental.repository.RoleRepository;
import com.example.gestiondocumental.security.JwtTokenProvider;
import com.example.gestiondocumental.service.UserService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    @Autowired
    private AuthenticationManager authenticationManager;

    @Autowired
    private UserService userService;

    @Autowired
    private RoleRepository roleRepository;

    @Autowired
    private JwtTokenProvider tokenProvider;

    @PostMapping(value = "/login", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<Map<String, String>> authenticateUser(@RequestBody LoginRequest loginRequest) {
        try {
            Authentication authentication = authenticationManager.authenticate(
                    new UsernamePasswordAuthenticationToken(loginRequest.getUsername(), loginRequest.getPassword())
            );

            SecurityContextHolder.getContext().setAuthentication(authentication);

            UserEntity user = userService.getUserByUsername(loginRequest.getUsername());
            String jwt = tokenProvider.generateToken(user);

            // Devuelve JSON con mensaje de éxito y token
            return ResponseEntity.ok(Map.of(
                    "message", "Usuario correcto",
                    "token", jwt
            ));
        } catch (AuthenticationException e) {
            // Devuelve mensaje de error cuando las credenciales son incorrectas
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(
                    Map.of("message", "Usuario y contraseña incorrectas")
            );
        }
    }

    @PostMapping(value = "/register", produces = MediaType.APPLICATION_JSON_VALUE)
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<UserEntity> registerUser(@RequestBody UserEntity user) {

        if (user.getRole() == null || user.getRole().getName() == null) {
            RoleEntity defaultRole = roleRepository.findByName(RoleEntity.RoleName.LECTURA);
            user.setRole(defaultRole);
        } else {
            RoleEntity role = roleRepository.findByName(user.getRole().getName());
            if (role == null) {
                throw new RuntimeException("Rol no encontrado");
            }
            user.setRole(role);
        }

        UserEntity createdUser = userService.createUser(user);
        return ResponseEntity.ok(createdUser);
    }

    // Endpoint temporal público para generar hash BCrypt (solo para desarrollo/staging)
    @PostMapping(value = "/hash-password", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<Map<String, String>> generatePasswordHash(@RequestBody Map<String, String> request) {
        String password = request.get("password");
        if (password == null || password.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("error", "Password es requerido"));
        }
        
        org.springframework.security.crypto.password.PasswordEncoder encoder = 
            new org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder();
        String hash = encoder.encode(password);
        
        return ResponseEntity.ok(Map.of(
            "password", password,
            "hash", hash
        ));
    }
}
