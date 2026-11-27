package __PACKAGE__.config;

import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;

/**
 * Affiche au démarrage l'URL de l'API et ce qui est accessible sans authentification.
 * À supprimer ou adapter une fois l'authentification branchée.
 */
@Slf4j
@Component
public class ApiReadyLogger {

  @EventListener(ApplicationReadyEvent.class)
  void onReady(ApplicationReadyEvent event) {
    Environment env = event.getApplicationContext().getEnvironment();
    String url = "http://localhost:" + env.getProperty("local.server.port", "8080")
        + env.getProperty("server.servlet.context-path", "");

    log.info("""

        API prête : {}
          Public           : curl {}/health   → {"status":"UP"}
          Tout le reste    : authentification requise → 401 (voir config/SecurityConfig.java)
        """, url, url);
  }
}
