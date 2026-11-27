package __PACKAGE__.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;

/**
 * Sécurité de l'API REST, point de départ :
 * - /health est public (vérifier que l'API répond) ;
 * - tout le reste exige d'être authentifié → 401 tant que l'authentification n'est pas branchée.
 *
 * Les chemins sont relatifs au context-path : "/health" correspond à l'URL /api/health.
 */
@Configuration
public class SecurityConfig {

  @Bean
  SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
    return http
        .authorizeHttpRequests(auth -> auth
            .requestMatchers("/health").permitAll()
            .anyRequest().authenticated())
        // API REST appelée par Angular : pas de session serveur, pas de page de login HTML
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .csrf(AbstractHttpConfigurer::disable)          // pas de cookie de session, donc pas de CSRF à protéger
        .formLogin(AbstractHttpConfigurer::disable)
        .httpBasic(AbstractHttpConfigurer::disable)
        .logout(AbstractHttpConfigurer::disable)
        // Non authentifié : 401 sans corps (au lieu d'une redirection vers /login)
        .exceptionHandling(e -> e.authenticationEntryPoint(new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED)))
        .build();
  }

  /**
   * Aucun utilisateur pour l'instant. Ce bean empêche aussi Spring de créer l'utilisateur
   * "user" avec un mot de passe aléatoire ("Using generated security password").
   * À remplacer par le vrai mécanisme (utilisateurs en base, JWT…).
   */
  @Bean
  UserDetailsService userDetailsService() {
    return new InMemoryUserDetailsManager();
  }
}
