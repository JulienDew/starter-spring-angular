package __PACKAGE__.health;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * GET /api/health → {"status":"UP"}
 * Public (voir SecurityConfig) : vérifie en un appel que l'API, le proxy ng serve et Nginx répondent.
 */
@RestController
public class HealthController {

  record Health(String status) {}

  @GetMapping("/health")
  Health health() {
    return new Health("UP");
  }
}
